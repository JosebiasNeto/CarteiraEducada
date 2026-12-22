import { createHash, randomBytes } from 'node:crypto';
import type { Auth } from 'firebase-admin/auth';
import { DataStore } from '../engine/store.js';

export interface OAuthClientDoc {
  clientId: string;
  clientName: string;
  redirectUris: string[];
  createdAt: string;
}

export interface OAuthCodeDoc {
  code: string;
  clientId: string;
  clientName: string;
  uid: string;
  redirectUri: string;
  codeChallenge: string;
  codeChallengeMethod: 'S256';
  expiresAtMs: number;
}

export interface OAuthTokenDoc {
  tokenHash: string;
  refreshTokenHash: string;
  clientId: string;
  clientName: string;
  uid: string;
  expiresAtMs: number;
  createdAt: string;
}

export interface VerifiedSession {
  uid: string;
  clientId: string;
  clientName: string;
}

const FORBIDDEN_SCHEMES = new Set([
  'javascript',
  'data',
  'file',
  'blob',
  'vbscript',
  'about',
  'ftp',
  'ftps',
  'ws',
  'wss',
  'mailto',
  'tel',
  'view-source',
  'filesystem',
]);

const CONTROL_CHAR_REGEX = /[\u0000-\u001F\u007F]/;
const CLIENT_NAME_STRIP_REGEX =
  /[\u0000-\u001F\u007F-\u009F\u061C\u200E\u200F\u202A-\u202E\u2066-\u2069]/g;
const CUSTOM_SCHEME_REGEX = /^[a-z][a-z0-9+.-]*$/;

export function isAllowedRedirectUri(uri: string): boolean {
  if (typeof uri !== 'string' || uri.length === 0) return false;
  if (uri !== uri.trim()) return false;
  if (CONTROL_CHAR_REGEX.test(uri)) return false;

  let parsed: URL;
  try {
    parsed = new URL(uri);
  } catch {
    return false;
  }

  if (parsed.username !== '' || parsed.password !== '') return false;

  const schemeEnd = uri.indexOf(':');
  if (schemeEnd <= 0) return false;

  // Bloqueia userinfo vazio (ex.: https://@host/cb ou https://:@host/cb),
  // onde URL.username e URL.password ficam vazios no parser WHATWG.
  if (uri.slice(schemeEnd + 1, schemeEnd + 3) === '//') {
    const afterSlashes = uri.slice(schemeEnd + 3);
    const authorityEnd = afterSlashes.search(/[/?#]/);
    const authority = authorityEnd === -1 ? afterSlashes : afterSlashes.slice(0, authorityEnd);
    if (authority.includes('@')) return false;
  }

  const scheme = parsed.protocol.slice(0, -1).toLowerCase();
  if (scheme === 'https') {
    return parsed.hostname.length > 0;
  }
  if (scheme === 'http') {
    const host = parsed.hostname.toLowerCase();
    return host === 'localhost' || host === '127.0.0.1' || host === '[::1]';
  }
  if (FORBIDDEN_SCHEMES.has(scheme)) return false;
  if (!CUSTOM_SCHEME_REGEX.test(scheme)) return false;

  const rest = uri.slice(schemeEnd + 1);
  if (!rest || rest === '//') return false;
  return true;
}

function sanitizeClientName(raw?: string): string {
  const cleaned = (raw ?? '')
    .replace(CLIENT_NAME_STRIP_REGEX, '')
    .trim()
    .slice(0, 80)
    .trim();
  return cleaned || 'Cliente MCP';
}

function sha256Hex(value: string): string {
  return createHash('sha256').update(value).digest('hex');
}

function pkceS256(verifier: string): string {
  return createHash('sha256').update(verifier).digest('base64url');
}

export class OAuthService {
  constructor(
    private readonly store: DataStore,
    private readonly options: {
      firebaseAuth?: Auth;
      allowDevAuth?: boolean;
      nowMs?: () => number;
    } = {},
  ) {}

  private nowMs(): number {
    return this.options.nowMs ? this.options.nowMs() : Date.now();
  }

  async registerClient(input: {
    clientName?: string;
    redirectUris: string[];
  }): Promise<OAuthClientDoc> {
    if (!Array.isArray(input.redirectUris) || input.redirectUris.length === 0) {
      throw new Error('redirect_uris é obrigatório.');
    }
    for (const uri of input.redirectUris) {
      if (typeof uri !== 'string' || !isAllowedRedirectUri(uri)) {
        throw new Error('redirect_uri inválido ou não permitido.');
      }
    }
    const clientId = `ce_cli_${randomBytes(12).toString('hex')}`;
    const doc: OAuthClientDoc = {
      clientId,
      clientName: sanitizeClientName(input.clientName),
      redirectUris: input.redirectUris,
      createdAt: new Date(this.nowMs()).toISOString(),
    };
    await this.store.set(`oauthClients/${clientId}`, doc as unknown as Record<string, unknown>);
    return doc;
  }

  async getClient(clientId: string): Promise<OAuthClientDoc | null> {
    return (await this.store.get(`oauthClients/${clientId}`)) as OAuthClientDoc | null;
  }

  async resolveUidFromCredential(input: {
    idToken?: string;
    devUid?: string;
  }): Promise<string> {
    if (input.idToken && this.options.firebaseAuth) {
      const decoded = await this.options.firebaseAuth.verifyIdToken(input.idToken);
      return decoded.uid;
    }
    if (this.options.allowDevAuth && input.devUid && input.devUid.trim().length > 0) {
      return input.devUid.trim();
    }
    throw new Error('Credencial inválida ou autenticação Firebase não fornecida.');
  }

  async validateAuthorizationRequest(params: {
    clientId: string;
    redirectUri: string;
    codeChallenge: string;
    codeChallengeMethod: string;
  }): Promise<OAuthClientDoc> {
    if (params.codeChallengeMethod !== 'S256') {
      throw new Error('code_challenge_method deve ser S256 (OAuth 2.1).');
    }
    if (!params.codeChallenge || params.codeChallenge.trim().length === 0) {
      throw new Error('code_challenge é obrigatório.');
    }
    if (!params.clientId || params.clientId.trim().length === 0) {
      throw new Error('client_id é obrigatório.');
    }
    const client = await this.getClient(params.clientId);
    if (!client) {
      throw new Error('Cliente OAuth não registrado.');
    }
    if (!params.redirectUri || !client.redirectUris.includes(params.redirectUri)) {
      throw new Error('redirect_uri não autorizado para este cliente.');
    }
    if (!isAllowedRedirectUri(params.redirectUri)) {
      throw new Error('redirect_uri inválido ou não permitido.');
    }
    return client;
  }

  async createAuthorizationCode(params: {
    clientId: string;
    redirectUri: string;
    codeChallenge: string;
    codeChallengeMethod: string;
    uid: string;
  }): Promise<string> {
    const client = await this.validateAuthorizationRequest(params);

    const code = randomBytes(24).toString('base64url');
    const doc: OAuthCodeDoc = {
      code,
      clientId: client.clientId,
      clientName: client.clientName,
      uid: params.uid,
      redirectUri: params.redirectUri,
      codeChallenge: params.codeChallenge,
      codeChallengeMethod: 'S256',
      expiresAtMs: this.nowMs() + 5 * 60 * 1000,
    };
    await this.store.set(`oauthCodes/${sha256Hex(code)}`, doc as unknown as Record<string, unknown>);
    return code;
  }

  async exchangeAuthorizationCode(params: {
    code: string;
    clientId?: string;
    redirectUri: string;
    codeVerifier: string;
  }): Promise<{
    access_token: string;
    refresh_token: string;
    token_type: 'Bearer';
    expires_in: number;
  }> {
    const codeKey = `oauthCodes/${sha256Hex(params.code)}`;
    const codeDoc = (await this.store.get(codeKey)) as OAuthCodeDoc | null;
    if (!codeDoc) {
      throw new Error('Código de autorização inválido ou já utilizado.');
    }
    await this.store.delete(codeKey);

    if (codeDoc.expiresAtMs < this.nowMs()) {
      throw new Error('Código de autorização expirado.');
    }
    if (params.clientId && codeDoc.clientId !== params.clientId) {
      throw new Error('client_id não confere.');
    }
    if (codeDoc.redirectUri !== params.redirectUri) {
      throw new Error('redirect_uri não confere.');
    }
    if (pkceS256(params.codeVerifier) !== codeDoc.codeChallenge) {
      throw new Error('Falha na verificação PKCE (code_verifier inválido).');
    }

    return this.issueTokens({
      uid: codeDoc.uid,
      clientId: codeDoc.clientId,
      clientName: codeDoc.clientName,
    });
  }

  async exchangeRefreshToken(refreshToken: string): Promise<{
    access_token: string;
    refresh_token: string;
    token_type: 'Bearer';
    expires_in: number;
  }> {
    const refreshHash = sha256Hex(refreshToken);
    const all = await this.store.listCollection('oauthTokens');
    const existing = all.find(
      (item) => (item.data as unknown as OAuthTokenDoc).refreshTokenHash === refreshHash,
    );
    if (!existing) {
      throw new Error('refresh_token inválido.');
    }
    const oldDoc = existing.data as unknown as OAuthTokenDoc;
    await this.store.delete(`oauthTokens/${existing.id}`);
    return this.issueTokens({
      uid: oldDoc.uid,
      clientId: oldDoc.clientId,
      clientName: oldDoc.clientName,
    });
  }

  private async issueTokens(session: VerifiedSession) {
    const accessToken = `ce_at_${randomBytes(32).toString('base64url')}`;
    const refreshToken = `ce_rt_${randomBytes(32).toString('base64url')}`;
    const tokenHash = sha256Hex(accessToken);
    const refreshTokenHash = sha256Hex(refreshToken);
    const expiresInSec = 3600 * 24;

    const doc: OAuthTokenDoc = {
      tokenHash,
      refreshTokenHash,
      clientId: session.clientId,
      clientName: session.clientName,
      uid: session.uid,
      expiresAtMs: this.nowMs() + expiresInSec * 1000,
      createdAt: new Date(this.nowMs()).toISOString(),
    };
    await this.store.set(`oauthTokens/${tokenHash}`, doc as unknown as Record<string, unknown>);

    return {
      access_token: accessToken,
      refresh_token: refreshToken,
      token_type: 'Bearer' as const,
      expires_in: expiresInSec,
    };
  }

  async verifyAccessToken(bearerToken: string): Promise<VerifiedSession | null> {
    if (!bearerToken) return null;
    const tokenHash = sha256Hex(bearerToken);
    const doc = (await this.store.get(`oauthTokens/${tokenHash}`)) as OAuthTokenDoc | null;
    if (!doc || doc.expiresAtMs < this.nowMs()) {
      return null;
    }
    return {
      uid: doc.uid,
      clientId: doc.clientId,
      clientName: doc.clientName,
    };
  }
}
