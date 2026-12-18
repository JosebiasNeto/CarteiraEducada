import { createHash } from 'node:crypto';
import type { AddressInfo } from 'node:net';
import { describe, expect, it } from 'vitest';
import { MutationEngine } from '../src/engine/mutation_engine.js';
import { InMemoryDataStore } from '../src/engine/store.js';
import { createMcpExpressApp } from '../src/http/app.js';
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

  it('renderiza tela de login real Firebase (E-mail/Senha e Google) e usa publicBaseUrl nos metadados OAuth', async () => {
    const store = new InMemoryDataStore();
    const engine = new MutationEngine(store);
    const oauth = new OAuthService(store, { allowDevAuth: false });
    const app = createMcpExpressApp({
      engine,
      oauth,
      publicBaseUrl: 'https://carteiraeducada.web.app',
      allowDevAuth: false,
      firebaseWebConfig: {
        apiKey: 'AIzaTestKey',
        authDomain: 'carteiraeducada.firebaseapp.com',
        projectId: 'carteiraeducada',
        appId: '1:473273191234:web:test',
      },
    });

    const server = await new Promise<ReturnType<typeof app.listen>>((resolve) => {
      const s = app.listen(0, '127.0.0.1', () => resolve(s));
    });

    try {
      const { port } = server.address() as AddressInfo;
      const base = `http://127.0.0.1:${port}`;

      const metaRes = await fetch(`${base}/.well-known/oauth-authorization-server`);
      expect(metaRes.status).toBe(200);
      const meta = (await metaRes.json()) as {
        issuer: string;
        authorization_endpoint: string;
      };
      expect(meta.issuer).toBe('https://carteiraeducada.web.app');
      expect(meta.authorization_endpoint).toBe('https://carteiraeducada.web.app/oauth/authorize');

      const authRes = await fetch(
        `${base}/oauth/authorize?client_id=c1&redirect_uri=https%3A%2F%2Fclaude.ai%2Fcb&code_challenge=abc&code_challenge_method=S256`,
      );
      expect(authRes.status).toBe(200);
      const html = await authRes.text();
      expect(html).toContain('Entrar com Google');
      expect(html).toContain('Entrar e autorizar');
      expect(html).toContain('signInWithEmailAndPassword');
      expect(html).not.toContain('name="dev_uid"');
      expect(html).not.toContain('Firebase ID Token (cole após autenticar');
    } finally {
      await new Promise<void>((resolve, reject) => {
        server.close((err) => (err ? reject(err) : resolve()));
      });
    }
  });
});
