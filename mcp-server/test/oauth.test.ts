import { createHash } from 'node:crypto';
import { describe, expect, it } from 'vitest';
import { InMemoryDataStore } from '../src/engine/store.js';
import { OAuthService } from '../src/oauth/oauth_service.js';

describe('OAuthService (OAuth 2.1 + PKCE S256)', () => {
  it('registra cliente, emite código com PKCE S256, troca por Bearer token e valida sessão', async () => {
    const store = new InMemoryDataStore();
    const oauth = new OAuthService(store, { allowDevAuth: true });

    const client = await oauth.registerClient({
      clientName: 'Claude Desktop',
      redirectUris: ['https://claude.ai/api/mcp/auth_callback'],
    });
    expect(client.clientId).toMatch(/^ce_cli_/);

    const verifier = 'teste_verifier_super_seguro_1234567890';
    const challenge = createHash('sha256').update(verifier).digest('base64url');
    const uid = await oauth.resolveUidFromCredential({ devUid: 'neto_uid' });

    const code = await oauth.createAuthorizationCode({
      clientId: client.clientId,
      redirectUri: 'https://claude.ai/api/mcp/auth_callback',
      codeChallenge: challenge,
      codeChallengeMethod: 'S256',
      uid,
    });

    const tokens = await oauth.exchangeAuthorizationCode({
      code,
      clientId: client.clientId,
      redirectUri: 'https://claude.ai/api/mcp/auth_callback',
      codeVerifier: verifier,
    });

    expect(tokens.token_type).toBe('Bearer');
    const session = await oauth.verifyAccessToken(tokens.access_token);
    expect(session).toEqual({
      uid: 'neto_uid',
      clientId: client.clientId,
      clientName: 'Claude Desktop',
    });

    // Código não pode ser reutilizado
    await expect(
      oauth.exchangeAuthorizationCode({
        code,
        clientId: client.clientId,
        redirectUri: 'https://claude.ai/api/mcp/auth_callback',
        codeVerifier: verifier,
      }),
    ).rejects.toThrow();
  });
});
