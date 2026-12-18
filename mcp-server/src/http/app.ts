import { StreamableHTTPServerTransport } from '@modelcontextprotocol/sdk/server/streamableHttp.js';
import express, { Request, Response } from 'express';
import { MutationEngine } from '../engine/mutation_engine.js';
import { createCarteiraMcpServer } from '../mcp/server.js';
import { OAuthService } from '../oauth/oauth_service.js';

function baseUrlFromReq(req: Request, configuredBaseUrl?: string): string {
  if (configuredBaseUrl && configuredBaseUrl.trim().length > 0) {
    return configuredBaseUrl.replace(/\/+$/, '');
  }
  const proto = req.header('x-forwarded-proto') || req.protocol || 'http';
  const host = req.header('x-forwarded-host') || req.header('host') || 'localhost:8787';
  return `${proto}://${host}`;
}

function escapeHtml(value: string): string {
  return value
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;');
}

export interface FirebaseWebConfig {
  apiKey: string;
  authDomain: string;
  projectId: string;
  appId: string;
}

function renderProductionAuthPage(params: {
  clientId: string;
  redirectUri: string;
  state: string;
  codeChallenge: string;
  codeChallengeMethod: string;
  firebaseWebConfig: FirebaseWebConfig;
}): string {
  const {
    clientId,
    redirectUri,
    state,
    codeChallenge,
    codeChallengeMethod,
    firebaseWebConfig,
  } = params;
  const serializedConfig = JSON.stringify(firebaseWebConfig).replace(/</g, '\\u003c');
  return `<!doctype html>
<html lang="pt-BR">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width,initial-scale=1" />
  <title>Conectar ao Carteira Educada</title>
  <style>
    body { font-family: system-ui, -apple-system, sans-serif; background:#0D1319; color:#F4F6F8; display:flex; min-height:100vh; align-items:center; justify-content:center; margin:0; padding:24px; }
    .card { background:#131B23; border:1px solid #253240; border-radius:16px; max-width:420px; width:100%; padding:24px; box-sizing:border-box; }
    h1 { font-size:20px; margin:0 0 8px; color:#F7BB32; }
    p { color:#9BA8B6; font-size:14px; line-height:1.5; margin:0 0 16px; }
    label { display:block; margin-top:12px; font-size:13px; color:#9BA8B6; }
    input[type="email"], input[type="password"] { width:100%; box-sizing:border-box; margin-top:6px; padding:10px 12px; border-radius:10px; border:1px solid #253240; background:#0B1015; color:#F4F6F8; font-size:14px; }
    button { margin-top:14px; width:100%; padding:12px; border-radius:12px; border:none; font-weight:700; font-size:14px; cursor:pointer; }
    .btn-primary { background:#F7BB32; color:#0D1319; }
    .btn-google { background:#1B2530; color:#F4F6F8; border:1px solid #2B3A4A; }
    .btn-link { background:transparent; color:#F7BB32; font-weight:600; margin-top:8px; padding:8px; }
    .divider { text-align:center; color:#6B7987; font-size:12px; margin:16px 0 4px; }
    .error { color:#F87171; font-size:13px; margin-top:12px; min-height:18px; }
    button:disabled { opacity:0.6; cursor:not-allowed; }
  </style>
</head>
<body>
  <div class="card">
    <h1>Carteira Educada MCP</h1>
    <p>Entre com sua conta do Carteira Educada para autorizar sua IA a ler e atualizar seus relatórios financeiros. Você poderá desfazer qualquer ação no app.</p>

    <button id="google-btn" type="button" class="btn-google">Entrar com Google</button>
    <div class="divider">ou use e-mail e senha</div>

    <form id="login-form">
      <label>E-mail
        <input id="email" type="email" autocomplete="email" required />
      </label>
      <label>Senha
        <input id="password" type="password" autocomplete="current-password" minlength="6" required />
      </label>
      <button id="submit-btn" type="submit" class="btn-primary">Entrar e autorizar</button>
    </form>

    <button id="toggle-mode" type="button" class="btn-link">Primeira vez? Criar conta</button>
    <div id="error-box" class="error" role="alert"></div>

    <form id="confirm-form" method="post" action="/oauth/authorize/confirm" style="display:none;">
      <input type="hidden" name="client_id" value="${escapeHtml(clientId)}" />
      <input type="hidden" name="redirect_uri" value="${escapeHtml(redirectUri)}" />
      <input type="hidden" name="state" value="${escapeHtml(state)}" />
      <input type="hidden" name="code_challenge" value="${escapeHtml(codeChallenge)}" />
      <input type="hidden" name="code_challenge_method" value="${escapeHtml(codeChallengeMethod)}" />
      <input type="hidden" id="id-token-input" name="id_token" value="" />
    </form>
  </div>

  <script type="module">
    import { initializeApp } from 'https://www.gstatic.com/firebasejs/11.6.0/firebase-app.js';
    import {
      getAuth,
      GoogleAuthProvider,
      signInWithPopup,
      signInWithEmailAndPassword,
      createUserWithEmailAndPassword,
    } from 'https://www.gstatic.com/firebasejs/11.6.0/firebase-auth.js';

    const app = initializeApp(${serializedConfig});
    const auth = getAuth(app);

    const googleBtn = document.getElementById('google-btn');
    const loginForm = document.getElementById('login-form');
    const submitBtn = document.getElementById('submit-btn');
    const toggleBtn = document.getElementById('toggle-mode');
    const errorBox = document.getElementById('error-box');
    const confirmForm = document.getElementById('confirm-form');
    const tokenInput = document.getElementById('id-token-input');

    let isRegister = false;

    function friendlyError(err) {
      const code = (err && err.code) || '';
      if (code === 'auth/invalid-credential' || code === 'auth/wrong-password' || code === 'auth/user-not-found') {
        return 'E-mail ou senha inválidos.';
      }
      if (code === 'auth/email-already-in-use') {
        return 'Este e-mail já possui conta.';
      }
      if (code === 'auth/weak-password') {
        return 'Use uma senha com pelo menos 6 caracteres.';
      }
      if (code === 'auth/popup-closed-by-user') {
        return 'Login com Google cancelado.';
      }
      return 'Não foi possível autenticar agora. Tente novamente.';
    }

    function setBusy(busy) {
      googleBtn.disabled = busy;
      submitBtn.disabled = busy;
      toggleBtn.disabled = busy;
    }

    async function completeWithUser(user) {
      const token = await user.getIdToken();
      tokenInput.value = token;
      confirmForm.submit();
    }

    toggleBtn.addEventListener('click', () => {
      isRegister = !isRegister;
      errorBox.textContent = '';
      submitBtn.textContent = isRegister ? 'Criar conta e autorizar' : 'Entrar e autorizar';
      toggleBtn.textContent = isRegister ? 'Já tenho conta — Entrar' : 'Primeira vez? Criar conta';
    });

    googleBtn.addEventListener('click', async () => {
      errorBox.textContent = '';
      setBusy(true);
      try {
        const result = await signInWithPopup(auth, new GoogleAuthProvider());
        await completeWithUser(result.user);
      } catch (err) {
        errorBox.textContent = friendlyError(err);
        setBusy(false);
      }
    });

    loginForm.addEventListener('submit', async (ev) => {
      ev.preventDefault();
      errorBox.textContent = '';
      setBusy(true);
      try {
        const email = document.getElementById('email').value.trim();
        const password = document.getElementById('password').value;
        const cred = isRegister
          ? await createUserWithEmailAndPassword(auth, email, password)
          : await signInWithEmailAndPassword(auth, email, password);
        await completeWithUser(cred.user);
      } catch (err) {
        errorBox.textContent = friendlyError(err);
        setBusy(false);
      }
    });
  </script>
</body>
</html>`;
}

export function createMcpExpressApp(params: {
  engine: MutationEngine;
  oauth: OAuthService;
  publicBaseUrl?: string;
  allowDevAuth?: boolean;
  firebaseWebConfig?: FirebaseWebConfig;
}) {
  const {
    engine,
    oauth,
    publicBaseUrl,
    allowDevAuth = false,
    firebaseWebConfig,
  } = params;
  const app = express();
  app.use(express.json({ limit: '4mb' }));
  app.use(express.urlencoded({ extended: false }));

  app.get('/health', (_req, res) => {
    res.json({ ok: true, service: 'carteira-educada-mcp', version: '2.0.0' });
  });

  // RFC 9728 — Protected Resource Metadata (descoberta automática pelo ChatGPT/Claude/Gemini)
  app.get('/.well-known/oauth-protected-resource', (req, res) => {
    const base = baseUrlFromReq(req, publicBaseUrl);
    res.json({
      resource: `${base}/mcp`,
      authorization_servers: [base],
      bearer_methods_supported: ['header'],
      scopes_supported: ['carteira:read', 'carteira:write'],
    });
  });

  // RFC 8414 — Authorization Server Metadata
  app.get('/.well-known/oauth-authorization-server', (req, res) => {
    const base = baseUrlFromReq(req, publicBaseUrl);
    res.json({
      issuer: base,
      authorization_endpoint: `${base}/oauth/authorize`,
      token_endpoint: `${base}/oauth/token`,
      registration_endpoint: `${base}/oauth/register`,
      response_types_supported: ['code'],
      grant_types_supported: ['authorization_code', 'refresh_token'],
      code_challenge_methods_supported: ['S256'],
      token_endpoint_auth_methods_supported: ['none'],
      scopes_supported: ['carteira:read', 'carteira:write'],
    });
  });

  // Dynamic Client Registration (RFC 7591)
  app.post('/oauth/register', async (req, res) => {
    try {
      const redirectUris = Array.isArray(req.body?.redirect_uris)
        ? (req.body.redirect_uris as string[])
        : [];
      const client = await oauth.registerClient({
        clientName: typeof req.body?.client_name === 'string' ? req.body.client_name : 'Cliente MCP',
        redirectUris,
      });
      res.status(201).json({
        client_id: client.clientId,
        client_name: client.clientName,
        redirect_uris: client.redirectUris,
        token_endpoint_auth_method: 'none',
        grant_types: ['authorization_code', 'refresh_token'],
        response_types: ['code'],
      });
    } catch (err) {
      res.status(400).json({ error: 'invalid_client_metadata', error_description: (err as Error).message });
    }
  });

  // Tela de consentimento OAuth 2.1
  app.get('/oauth/authorize', (req, res) => {
    const clientId = String(req.query.client_id ?? '');
    const redirectUri = String(req.query.redirect_uri ?? '');
    const state = String(req.query.state ?? '');
    const codeChallenge = String(req.query.code_challenge ?? '');
    const codeChallengeMethod = String(req.query.code_challenge_method ?? 'S256');

    if (!allowDevAuth && firebaseWebConfig) {
      res.type('html').send(
        renderProductionAuthPage({
          clientId,
          redirectUri,
          state,
          codeChallenge,
          codeChallengeMethod,
          firebaseWebConfig,
        }),
      );
      return;
    }

    res.type('html').send(`<!doctype html>
<html lang="pt-BR">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width,initial-scale=1" />
  <title>Conectar ao Carteira Educada</title>
  <style>
    body { font-family: system-ui, sans-serif; background:#0D1319; color:#F4F6F8; display:flex; min-height:100vh; align-items:center; justify-content:center; margin:0; padding:24px; }
    .card { background:#131B23; border:1px solid #253240; border-radius:16px; max-width:420px; width:100%; padding:24px; }
    h1 { font-size:20px; margin:0 0 8px; color:#F7BB32; }
    p { color:#9BA8B6; font-size:14px; line-height:1.5; }
    label { display:block; margin-top:14px; font-size:13px; color:#9BA8B6; }
    input { width:100%; box-sizing:border-box; margin-top:6px; padding:10px 12px; border-radius:10px; border:1px solid #253240; background:#0B1015; color:#F4F6F8; }
    button { margin-top:18px; width:100%; padding:12px; border-radius:12px; border:none; background:#F7BB32; color:#0D1319; font-weight:700; cursor:pointer; }
  </style>
</head>
<body>
  <div class="card">
    <h1>Carteira Educada MCP</h1>
    <p>Autorize sua IA a ler e atualizar seus relatórios financeiros no Carteira Educada. Você poderá desfazer qualquer ação no app.</p>
    <form method="post" action="/oauth/authorize/confirm">
      <input type="hidden" name="client_id" value="${escapeHtml(clientId)}" />
      <input type="hidden" name="redirect_uri" value="${escapeHtml(redirectUri)}" />
      <input type="hidden" name="state" value="${escapeHtml(state)}" />
      <input type="hidden" name="code_challenge" value="${escapeHtml(codeChallenge)}" />
      <input type="hidden" name="code_challenge_method" value="${escapeHtml(codeChallengeMethod)}" />
      ${
        allowDevAuth
          ? '<label>UID de teste local (modo dev)<input name="dev_uid" value="demo-user" required /></label>'
          : '<label>Firebase ID Token (cole após autenticar no app/web)<input name="id_token" required /></label>'
      }
      <button type="submit">Autorizar conexão</button>
    </form>
  </div>
</body>
</html>`);
  });

  app.post('/oauth/authorize/confirm', async (req, res) => {
    try {
      const uid = await oauth.resolveUidFromCredential({
        idToken: req.body?.id_token,
        devUid: req.body?.dev_uid,
      });
      const redirectUri = String(req.body?.redirect_uri ?? '');
      const state = String(req.body?.state ?? '');
      const code = await oauth.createAuthorizationCode({
        clientId: String(req.body?.client_id ?? ''),
        redirectUri,
        codeChallenge: String(req.body?.code_challenge ?? ''),
        codeChallengeMethod: String(req.body?.code_challenge_method ?? 'S256'),
        uid,
      });
      const url = new URL(redirectUri);
      url.searchParams.set('code', code);
      if (state) url.searchParams.set('state', state);
      res.redirect(url.toString());
    } catch (err) {
      res.status(400).json({ error: 'access_denied', error_description: (err as Error).message });
    }
  });

  app.post('/oauth/token', async (req, res) => {
    try {
      const grantType = String(req.body?.grant_type ?? '');
      if (grantType === 'authorization_code') {
        const tokens = await oauth.exchangeAuthorizationCode({
          code: String(req.body?.code ?? ''),
          clientId: req.body?.client_id ? String(req.body.client_id) : undefined,
          redirectUri: String(req.body?.redirect_uri ?? ''),
          codeVerifier: String(req.body?.code_verifier ?? ''),
        });
        res.json(tokens);
        return;
      }
      if (grantType === 'refresh_token') {
        const tokens = await oauth.exchangeRefreshToken(String(req.body?.refresh_token ?? ''));
        res.json(tokens);
        return;
      }
      res.status(400).json({ error: 'unsupported_grant_type' });
    } catch (err) {
      res.status(400).json({ error: 'invalid_grant', error_description: (err as Error).message });
    }
  });

  // Endpoint MCP Streamable HTTP (stateless por requisição, compatível com Cloud Functions/Run)
  const handleMcp = async (req: Request, res: Response) => {
    const authHeader = req.header('authorization') ?? '';
    const token = authHeader.toLowerCase().startsWith('bearer ')
      ? authHeader.slice(7).trim()
      : '';

    const session = await oauth.verifyAccessToken(token);
    if (!session) {
      const base = baseUrlFromReq(req, publicBaseUrl);
      res.setHeader(
        'WWW-Authenticate',
        `Bearer resource_metadata="${base}/.well-known/oauth-protected-resource"`,
      );
      res.status(401).json({ error: 'unauthorized' });
      return;
    }

    const server = createCarteiraMcpServer({
      engine,
      uid: session.uid,
      clientName: session.clientName,
    });
    const transport = new StreamableHTTPServerTransport({
      sessionIdGenerator: undefined,
    });

    res.on('close', () => {
      void transport.close();
      void server.close();
    });

    await server.connect(transport);
    await transport.handleRequest(req, res, req.body);
  };

  app.post('/mcp', handleMcp);
  app.get('/mcp', handleMcp);
  app.delete('/mcp', handleMcp);

  return app;
}
