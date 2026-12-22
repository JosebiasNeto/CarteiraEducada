import { createHash } from 'node:crypto';
import type { AddressInfo } from 'node:net';
import { describe, expect, it } from 'vitest';
import { MutationEngine } from '../src/engine/mutation_engine.js';
import { InMemoryDataStore } from '../src/engine/store.js';
import { createMcpExpressApp } from '../src/http/app.js';
import { OAuthService, isAllowedRedirectUri } from '../src/oauth/oauth_service.js';

const TEST_FIREBASE_WEB_CONFIG = {
  apiKey: 'AIzaTestKey',
  authDomain: 'carteiraeducada.firebaseapp.com',
  projectId: 'carteiraeducada',
  appId: '1:473273191234:web:test',
};

const WARNING_TEXT = 'Não reconhecemos este destino. Só continue se foi você quem iniciou a conexão.';

function expectSecurityHeaders(res: Response) {
  expect(res.headers.get('cache-control')).toBe('no-store');
  expect(res.headers.get('x-frame-options')).toBe('DENY');
  expect(res.headers.get('content-security-policy')).toBe("frame-ancestors 'none'");
  expect(res.headers.get('referrer-policy')).toBe('no-referrer');
}

async function withServer<T>(
  app: ReturnType<typeof createMcpExpressApp>,
  fn: (baseUrl: string) => Promise<T>,
): Promise<T> {
  const server = await new Promise<ReturnType<typeof app.listen>>((resolve) => {
    const s = app.listen(0, '127.0.0.1', () => resolve(s));
  });
  try {
    const { port } = server.address() as AddressInfo;
    return await fn(`http://127.0.0.1:${port}`);
  } finally {
    await new Promise<void>((resolve, reject) => {
      server.close((err) => (err ? reject(err) : resolve()));
    });
  }
}

describe('isAllowedRedirectUri', () => {
  it('aceita https, loopback http e esquemas próprios de app', () => {
    expect(isAllowedRedirectUri('https://claude.ai/api/mcp/auth_callback')).toBe(true);
    expect(isAllowedRedirectUri('http://localhost:3000/cb')).toBe(true);
    expect(isAllowedRedirectUri('http://127.0.0.1/cb')).toBe(true);
    expect(isAllowedRedirectUri('http://[::1]:8080/cb')).toBe(true);
    expect(isAllowedRedirectUri('cursor://anysphere.cursor-mcp/oauth/callback')).toBe(true);
    expect(isAllowedRedirectUri('com.example.app:/cb')).toBe(true);
  });

  it('recusa esquemas proibidos, http não local, URL inválida e URL com usuário/senha', () => {
    const invalidUris = [
      '',
      '   ',
      ' https://claude.ai/cb ',
      'https://claude.ai/cb\n',
      'not-a-url',
      'javascript:alert(1)',
      'JAVASCRIPT:alert(1)',
      'data:text/html,<script>alert(1)</script>',
      'file:///etc/passwd',
      'blob:https://claude.ai/123',
      'vbscript:msgbox(1)',
      'about:blank',
      'http://example.com/cb',
      'http://localhost.evil.com/cb',
      'https://user:pass@claude.ai/cb',
      'https://user@claude.ai/cb',
      'https://@claude.ai/cb',
      'cursor://',
    ];
    for (const uri of invalidUris) {
      expect(isAllowedRedirectUri(uri), uri).toBe(false);
    }
  });
});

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

  it('recusa esquemas proibidos no registerClient e sanitiza clientName', async () => {
    const store = new InMemoryDataStore();
    const oauth = new OAuthService(store, { allowDevAuth: true });

    await expect(
      oauth.registerClient({
        clientName: 'Evil',
        redirectUris: ['javascript:alert(1)'],
      }),
    ).rejects.toThrow();

    await expect(
      oauth.registerClient({
        clientName: 'Evil',
        redirectUris: ['https://claude.ai/cb', 'http://example.com/cb'],
      }),
    ).rejects.toThrow();

    const longName = `\u202e\u0007\n${'A'.repeat(100)}\u2066`;
    const client = await oauth.registerClient({
      clientName: longName,
      redirectUris: ['https://claude.ai/cb'],
    });
    expect(client.clientName).toBe('A'.repeat(80));
    expect(client.clientName.length).toBe(80);
  });

  it('recusa cliente não registrado e redirect_uri não registrado em createAuthorizationCode', async () => {
    const store = new InMemoryDataStore();
    const oauth = new OAuthService(store, { allowDevAuth: true });

    await expect(
      oauth.createAuthorizationCode({
        clientId: 'unregistered_client',
        redirectUri: 'https://claude.ai/cb',
        codeChallenge: 'abc',
        codeChallengeMethod: 'S256',
        uid: 'neto_uid',
      }),
    ).rejects.toThrow();
    expect(await oauth.getClient('unregistered_client')).toBeNull();

    const client = await oauth.registerClient({
      clientName: 'Claude',
      redirectUris: ['https://claude.ai/cb'],
    });
    await expect(
      oauth.createAuthorizationCode({
        clientId: client.clientId,
        redirectUri: 'https://evil.example/cb',
        codeChallenge: 'abc',
        codeChallengeMethod: 'S256',
        uid: 'neto_uid',
      }),
    ).rejects.toThrow();
  });

  it('renderiza tela de login real Firebase (E-mail/Senha e Google) em duas etapas e usa publicBaseUrl nos metadados OAuth', async () => {
    const store = new InMemoryDataStore();
    const engine = new MutationEngine(store);
    const oauth = new OAuthService(store, { allowDevAuth: false });
    const client = await oauth.registerClient({
      clientName: 'Claude',
      redirectUris: ['https://claude.ai/cb'],
    });
    const app = createMcpExpressApp({
      engine,
      oauth,
      publicBaseUrl: 'https://carteiraeducada.web.app',
      allowDevAuth: false,
      firebaseWebConfig: TEST_FIREBASE_WEB_CONFIG,
    });

    await withServer(app, async (base) => {
      const metaRes = await fetch(`${base}/.well-known/oauth-authorization-server`);
      expect(metaRes.status).toBe(200);
      const meta = (await metaRes.json()) as {
        issuer: string;
        authorization_endpoint: string;
      };
      expect(meta.issuer).toBe('https://carteiraeducada.web.app');
      expect(meta.authorization_endpoint).toBe('https://carteiraeducada.web.app/oauth/authorize');

      const authRes = await fetch(
        `${base}/oauth/authorize?client_id=${encodeURIComponent(client.clientId)}&redirect_uri=https%3A%2F%2Fclaude.ai%2Fcb&code_challenge=abc&code_challenge_method=S256&state=st1`,
      );
      expect(authRes.status).toBe(200);
      expectSecurityHeaders(authRes);
      const html = await authRes.text();
      expect(html).toContain('Entrar com Google');
      expect(html).toContain('>Entrar<');
      expect(html).toContain('Criar conta');
      expect(html).toContain('>Autorizar<');
      expect(html).toContain('>Cancelar<');
      expect(html.toLowerCase()).toContain('nome informado pelo aplicativo');
      expect(html).toContain('ler e alterar os dados financeiros do Carteira Educada');
      expect(html).toContain('https://carteiraeducada.web.app/privacidade.html');
      expect(html).toContain('signInWithEmailAndPassword');
      expect(html).not.toContain('Entrar e autorizar');
      expect(html).not.toContain('Criar conta e autorizar');
      expect(html).not.toContain('name="dev_uid"');
      expect(html).not.toContain('Firebase ID Token (cole após autenticar');
      expect(html).not.toContain(WARNING_TEXT);

      // Fluxo em duas etapas: login não envia o formulário automaticamente
      const googleHandler = html.slice(
        html.indexOf("googleBtn.addEventListener('click'"),
        html.indexOf("loginForm.addEventListener('submit'"),
      );
      const loginHandler = html.slice(
        html.indexOf("loginForm.addEventListener('submit'"),
        html.indexOf("authorizeBtn.addEventListener('click'"),
      );
      const authorizeHandler = html.slice(
        html.indexOf("authorizeBtn.addEventListener('click'"),
        html.indexOf("cancelBtn.addEventListener('click'"),
      );
      const cancelHandler = html.slice(
        html.indexOf("cancelBtn.addEventListener('click'"),
        html.indexOf('</script>'),
      );

      expect(googleHandler).toContain('enterConsentStep(result.user)');
      expect(googleHandler).not.toContain('confirmForm.submit()');
      expect(googleHandler).not.toContain('getIdToken');

      expect(loginHandler).toContain('enterConsentStep(cred.user)');
      expect(loginHandler).not.toContain('confirmForm.submit()');
      expect(loginHandler).not.toContain('getIdToken');

      expect(authorizeHandler).toContain('authenticatedUser.getIdToken(true)');
      expect(authorizeHandler).toContain('confirmForm.submit()');

      expect(html).toContain("accountEmailEl.textContent = user.email || '(sem e-mail)'");
      expect(html).not.toContain('innerHTML');

      expect(cancelHandler).toContain('window.location.assign(cancelUrl)');
      expect(html).toContain('https://claude.ai/cb?error=access_denied&state=st1');
    });
  });

  it('recusa cliente não registrado e redirect_uri não registrado no GET (prod e dev) e no confirm sem redirecionar', async () => {
    const store = new InMemoryDataStore();
    const engine = new MutationEngine(store);
    const oauthProd = new OAuthService(store, { allowDevAuth: false });
    const appProd = createMcpExpressApp({
      engine,
      oauth: oauthProd,
      allowDevAuth: false,
      firebaseWebConfig: TEST_FIREBASE_WEB_CONFIG,
    });

    const registered = await oauthProd.registerClient({
      clientName: 'Claude',
      redirectUris: ['https://claude.ai/cb'],
    });

    await withServer(appProd, async (base) => {
      const badClientRes = await fetch(
        `${base}/oauth/authorize?client_id=nao_existe&redirect_uri=https%3A%2F%2Fevil.example%2Fcb&code_challenge=abc&code_challenge_method=S256`,
        { redirect: 'manual' },
      );
      expect(badClientRes.status).toBe(400);
      expect(badClientRes.headers.get('location')).toBeNull();
      expectSecurityHeaders(badClientRes);
      const badClientHtml = await badClientRes.text();
      expect(badClientHtml).not.toContain('evil.example');
      expect(badClientHtml).not.toContain('<a ');

      const badRedirectRes = await fetch(
        `${base}/oauth/authorize?client_id=${encodeURIComponent(registered.clientId)}&redirect_uri=https%3A%2F%2Fevil.example%2Fcb&code_challenge=abc&code_challenge_method=S256`,
        { redirect: 'manual' },
      );
      expect(badRedirectRes.status).toBe(400);
      expect(badRedirectRes.headers.get('location')).toBeNull();
      expectSecurityHeaders(badRedirectRes);
      const badRedirectHtml = await badRedirectRes.text();
      expect(badRedirectHtml).not.toContain('evil.example');
      expect(badRedirectHtml).not.toContain('<a ');

      const confirmBadClient = await fetch(`${base}/oauth/authorize/confirm`, {
        method: 'POST',
        headers: { 'content-type': 'application/x-www-form-urlencoded' },
        body: new URLSearchParams({
          client_id: 'nao_existe',
          redirect_uri: 'https://evil.example/cb',
          code_challenge: 'abc',
          code_challenge_method: 'S256',
          id_token: 'fake',
        }),
        redirect: 'manual',
      });
      expect(confirmBadClient.status).toBe(400);
      expect(confirmBadClient.headers.get('location')).toBeNull();

      const confirmBadRedirect = await fetch(`${base}/oauth/authorize/confirm`, {
        method: 'POST',
        headers: { 'content-type': 'application/x-www-form-urlencoded' },
        body: new URLSearchParams({
          client_id: registered.clientId,
          redirect_uri: 'https://evil.example/cb',
          code_challenge: 'abc',
          code_challenge_method: 'S256',
          id_token: 'fake',
        }),
        redirect: 'manual',
      });
      expect(confirmBadRedirect.status).toBe(400);
      expect(confirmBadRedirect.headers.get('location')).toBeNull();
    });

    const oauthDev = new OAuthService(store, { allowDevAuth: true });
    const appDev = createMcpExpressApp({
      engine,
      oauth: oauthDev,
      allowDevAuth: true,
    });

    await withServer(appDev, async (base) => {
      const devBadRes = await fetch(
        `${base}/oauth/authorize?client_id=nao_existe&redirect_uri=https%3A%2F%2Fevil.example%2Fcb&code_challenge=abc&code_challenge_method=S256`,
        { redirect: 'manual' },
      );
      expect(devBadRes.status).toBe(400);
      expect(devBadRes.headers.get('location')).toBeNull();
      expectSecurityHeaders(devBadRes);
      const devBadHtml = await devBadRes.text();
      expect(devBadHtml).not.toContain('evil.example');

      const devOkRes = await fetch(
        `${base}/oauth/authorize?client_id=${encodeURIComponent(registered.clientId)}&redirect_uri=https%3A%2F%2Fclaude.ai%2Fcb&code_challenge=abc&code_challenge_method=S256`,
      );
      expect(devOkRes.status).toBe(200);
      expectSecurityHeaders(devOkRes);
    });
  });

  it('escapa HTML no nome do cliente e escapa < dentro do <script> para evitar XSS', async () => {
    const store = new InMemoryDataStore();
    const engine = new MutationEngine(store);
    const oauth = new OAuthService(store, { allowDevAuth: false });
    const client = await oauth.registerClient({
      clientName: '<script>alert("xss")</script><b>App</b>',
      redirectUris: ['https://claude.ai/cb'],
    });
    const app = createMcpExpressApp({
      engine,
      oauth,
      allowDevAuth: false,
      firebaseWebConfig: TEST_FIREBASE_WEB_CONFIG,
    });

    await withServer(app, async (base) => {
      const evilState = '</script><script>alert(1)</script>';
      const res = await fetch(
        `${base}/oauth/authorize?client_id=${encodeURIComponent(client.clientId)}&redirect_uri=https%3A%2F%2Fclaude.ai%2Fcb&code_challenge=abc&code_challenge_method=S256&state=${encodeURIComponent(evilState)}`,
      );
      expect(res.status).toBe(200);
      expectSecurityHeaders(res);
      const html = await res.text();
      expect(html).not.toContain('<script>alert("xss")</script>');
      expect(html).toContain('&lt;script&gt;alert(&quot;xss&quot;)&lt;/script&gt;&lt;b&gt;App&lt;/b&gt;');
      expect(html).not.toContain('</script><script>alert(1)</script>');
      expect(html.match(/<\/script>/g)?.length).toBe(1);
    });
  });

  it('exibe aviso para hosts desconhecidos, claude.ai.evil.com, loopback e app próprio, e omite para claude.ai e subdomínio', async () => {
    const store = new InMemoryDataStore();
    const engine = new MutationEngine(store);
    const oauth = new OAuthService(store, { allowDevAuth: false });
    const app = createMcpExpressApp({
      engine,
      oauth,
      allowDevAuth: false,
      firebaseWebConfig: TEST_FIREBASE_WEB_CONFIG,
    });

    const cases = [
      {
        uri: 'https://claude.ai/cb',
        expectedDest: 'claude.ai',
        expectWarning: false,
      },
      {
        uri: 'https://chatgpt.com/connector/oauth/abc',
        expectedDest: 'chatgpt.com',
        expectWarning: false,
      },
      {
        // Subdomínio que hospeda scripts de qualquer pessoa.
        uri: 'https://script.google.com/cb',
        expectedDest: 'script.google.com',
        expectWarning: true,
      },
      {
        uri: 'https://claude.ai.evil.com/cb',
        expectedDest: 'claude.ai.evil.com',
        expectWarning: true,
      },
      {
        uri: 'https://evil.example/cb',
        expectedDest: 'evil.example',
        expectWarning: true,
      },
      {
        uri: 'http://127.0.0.1:8080/cb',
        expectedDest: 'um aplicativo neste computador',
        expectWarning: true,
      },
      {
        uri: 'cursor://anysphere.cursor-mcp/oauth/callback',
        expectedDest: 'cursor://',
        expectWarning: true,
      },
    ];

    await withServer(app, async (base) => {
      for (const c of cases) {
        const client = await oauth.registerClient({
          clientName: 'App Teste',
          redirectUris: [c.uri],
        });
        const res = await fetch(
          `${base}/oauth/authorize?client_id=${encodeURIComponent(client.clientId)}&redirect_uri=${encodeURIComponent(c.uri)}&code_challenge=abc&code_challenge_method=S256`,
        );
        expect(res.status, c.uri).toBe(200);
        expectSecurityHeaders(res);
        const html = await res.text();
        expect(html, c.uri).toContain(c.expectedDest);
        if (c.expectWarning) {
          expect(html, c.uri).toContain(WARNING_TEXT);
        } else {
          expect(html, c.uri).not.toContain(WARNING_TEXT);
        }
      }
    });
  });
});
