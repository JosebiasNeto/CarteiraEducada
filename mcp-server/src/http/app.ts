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
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

function serializeForScript(value: unknown): string {
  return JSON.stringify(value)
    .replace(/</g, '\\u003c')
    .replace(/>/g, '\\u003e')
    .replace(/\u2028/g, '\\u2028')
    .replace(/\u2029/g, '\\u2029');
}

function setOAuthHtmlHeaders(res: Response): void {
  res.setHeader('Cache-Control', 'no-store');
  res.setHeader('X-Frame-Options', 'DENY');
  res.setHeader('Content-Security-Policy', "frame-ancestors 'none'");
  res.setHeader('Referrer-Policy', 'no-referrer');
}

// Só hosts exatos: subdomínios podem hospedar conteúdo de terceiros (ex.: script.google.com).
const KNOWN_REDIRECT_HOSTS = new Set([
  'claude.ai',
  'claude.com',
  'chatgpt.com',
  'chat.openai.com',
  'platform.openai.com',
  'gemini.google.com',
]);

function describeRedirectDestination(redirectUri: string): {
  label: string;
  isRecognizedHost: boolean;
} {
  const parsed = new URL(redirectUri);
  const scheme = parsed.protocol.slice(0, -1).toLowerCase();
  const host = parsed.hostname.toLowerCase();

  if (
    (scheme === 'http' || scheme === 'https') &&
    (host === 'localhost' || host === '127.0.0.1' || host === '[::1]')
  ) {
    return { label: 'um aplicativo neste computador', isRecognizedHost: false };
  }

  if (scheme === 'https') {
    const isRecognizedHost = KNOWN_REDIRECT_HOSTS.has(host);
    return { label: host, isRecognizedHost };
  }

  const schemeLabel = redirectUri.slice(scheme.length + 1).startsWith('//')
    ? `${scheme}://`
    : `${scheme}:`;
  return { label: schemeLabel, isRecognizedHost: false };
}

function renderAuthErrorPage(reason: string): string {
  return `<!doctype html>
<html lang="pt-BR">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width,initial-scale=1" />
  <title>Solicitação inválida — Carteira Educada</title>
  <style>
    body { font-family: system-ui, -apple-system, sans-serif; background:#0D1319; color:#F4F6F8; display:flex; min-height:100vh; align-items:center; justify-content:center; margin:0; padding:24px; }
    .card { background:#131B23; border:1px solid #253240; border-radius:16px; max-width:420px; width:100%; padding:24px; box-sizing:border-box; }
    h1 { font-size:20px; margin:0 0 12px; color:#F87171; }
    p { color:#9BA8B6; font-size:14px; line-height:1.5; margin:0 0 12px; }
    p:last-child { margin-bottom:0; }
  </style>
</head>
<body>
  <div class="card">
    <h1>Não foi possível iniciar a autorização</h1>
    <p>${escapeHtml(reason)}</p>
    <p>Feche esta página e tente conectar novamente pelo aplicativo que iniciou a solicitação.</p>
  </div>
</body>
</html>`;
}

export interface FirebaseWebConfig {
  apiKey: string;
  authDomain: string;
  projectId: string;
  appId: string;
}

function renderProductionAuthPage(params: {
  clientId: string;
  clientName: string;
  redirectUri: string;
  state: string;
  codeChallenge: string;
  codeChallengeMethod: string;
  firebaseWebConfig: FirebaseWebConfig;
}): string {
  const {
    clientId,
    clientName,
    redirectUri,
    state,
    codeChallenge,
    codeChallengeMethod,
    firebaseWebConfig,
  } = params;
  const destination = describeRedirectDestination(redirectUri);
  const cancelUrlObj = new URL(redirectUri);
  cancelUrlObj.searchParams.set('error', 'access_denied');
  if (state) cancelUrlObj.searchParams.set('state', state);
  const cancelUrl = cancelUrlObj.toString();

  const serializedConfig = serializeForScript(firebaseWebConfig);
  const serializedCancelUrl = serializeForScript(cancelUrl);

  const warningHtml = destination.isRecognizedHost
    ? ''
    : `\n    <div class="warning" role="alert">Não reconhecemos este destino. Só continue se foi você quem iniciou a conexão.</div>`;

  return `<!doctype html>
<html lang="pt-BR">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width,initial-scale=1" />
  <title>Conectar ao Carteira Educada</title>
  <style>
    [hidden] { display: none !important; }
    body { font-family: system-ui, -apple-system, sans-serif; background:#0D1319; color:#F4F6F8; display:flex; min-height:100vh; align-items:center; justify-content:center; margin:0; padding:24px; }
    .card { background:#131B23; border:1px solid #253240; border-radius:16px; max-width:440px; width:100%; padding:24px; box-sizing:border-box; }
    h1 { font-size:20px; margin:0 0 14px; color:#F7BB32; }
    p { color:#9BA8B6; font-size:14px; line-height:1.5; margin:0 0 14px; }
    p strong { color:#F4F6F8; }
    .app-box { background:#0B1015; border:1px solid #253240; border-radius:12px; padding:12px 14px; margin:0 0 14px; }
    .meta-label { font-size:11px; text-transform:uppercase; letter-spacing:0.04em; color:#6B7987; margin-bottom:2px; }
    .meta-value { font-size:14px; color:#F4F6F8; font-weight:600; margin-bottom:10px; word-break:break-word; }
    .destination { font-size:15px; font-weight:700; color:#F7BB32; word-break:break-word; }
    .warning { background:#2D1A1A; border:1px solid #7F1D1D; color:#FCA5A5; border-radius:10px; padding:10px 12px; font-size:13px; line-height:1.45; margin:0 0 14px; }
    .consent-box { background:#0B1015; border:1px solid #253240; border-radius:12px; padding:14px; margin:4px 0 6px; }
    .consent-box p { margin:0 0 10px; }
    .consent-box p:last-child { margin-bottom:0; }
    label { display:block; margin-top:12px; font-size:13px; color:#9BA8B6; }
    input[type="email"], input[type="password"] { width:100%; box-sizing:border-box; margin-top:6px; padding:10px 12px; border-radius:10px; border:1px solid #253240; background:#0B1015; color:#F4F6F8; font-size:14px; }
    button { margin-top:14px; width:100%; padding:12px; border-radius:12px; border:none; font-weight:700; font-size:14px; cursor:pointer; }
    .btn-primary { background:#F7BB32; color:#0D1319; }
    .btn-secondary { background:#1B2530; color:#F4F6F8; border:1px solid #2B3A4A; margin-top:10px; }
    .btn-google { background:#1B2530; color:#F4F6F8; border:1px solid #2B3A4A; margin-top:4px; }
    .btn-link { background:transparent; color:#F7BB32; font-weight:600; margin-top:8px; padding:8px; }
    .divider { text-align:center; color:#6B7987; font-size:12px; margin:16px 0 4px; }
    .error { color:#F87171; font-size:13px; margin-top:12px; min-height:18px; }
    .footer { margin-top:16px; padding-top:12px; border-top:1px solid #253240; text-align:center; font-size:12px; color:#6B7987; }
    .footer a { color:#F7BB32; text-decoration:none; }
    .footer a:hover { text-decoration:underline; }
    button:disabled { opacity:0.6; cursor:not-allowed; }
  </style>
</head>
<body>
  <div class="card">
    <h1>Carteira Educada MCP</h1>

    <div class="app-box">
      <div class="meta-label">Nome informado pelo aplicativo</div>
      <div class="meta-value">${escapeHtml(clientName)}</div>
      <div class="meta-label">Destino</div>
      <div class="destination">${escapeHtml(destination.label)}</div>
    </div>${warningHtml}

    <p>Ao autorizar, este aplicativo poderá <strong>ler e alterar os dados financeiros do Carteira Educada</strong>. Você poderá desfazer qualquer ação no app. Autorize somente se foi você quem iniciou esta conexão.</p>

    <div id="login-step">
      <button id="google-btn" type="button" class="btn-google">Entrar com Google</button>
      <div class="divider">ou use e-mail e senha</div>

      <form id="login-form">
        <label>E-mail
          <input id="email" type="email" autocomplete="email" required />
        </label>
        <label>Senha
          <input id="password" type="password" autocomplete="current-password" minlength="6" required />
        </label>
        <button id="submit-btn" type="submit" class="btn-primary">Entrar</button>
      </form>

      <button id="toggle-mode" type="button" class="btn-link">Primeira vez? Criar conta</button>
    </div>

    <div id="consent-step" hidden>
      <div class="consent-box">
        <p>Conta conectada: <strong id="account-email"></strong></p>
        <p>Confirmar acesso para enviar autorização ao destino: <strong>${escapeHtml(destination.label)}</strong></p>
      </div>
      <button id="authorize-btn" type="button" class="btn-primary">Autorizar</button>
      <button id="cancel-btn" type="button" class="btn-secondary">Cancelar</button>
    </div>

    <div id="error-box" class="error" role="alert"></div>

    <div class="footer">
      <a href="https://carteiraeducada.web.app/privacidade.html" target="_blank" rel="noopener noreferrer">Política de Privacidade</a>
    </div>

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
    const cancelUrl = ${serializedCancelUrl};

    const loginStep = document.getElementById('login-step');
    const consentStep = document.getElementById('consent-step');
    const accountEmailEl = document.getElementById('account-email');
    const googleBtn = document.getElementById('google-btn');
    const loginForm = document.getElementById('login-form');
    const submitBtn = document.getElementById('submit-btn');
    const toggleBtn = document.getElementById('toggle-mode');
    const authorizeBtn = document.getElementById('authorize-btn');
    const cancelBtn = document.getElementById('cancel-btn');
    const errorBox = document.getElementById('error-box');
    const confirmForm = document.getElementById('confirm-form');
    const tokenInput = document.getElementById('id-token-input');

    let isRegister = false;
    let authenticatedUser = null;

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

    function setConsentBusy(busy) {
      authorizeBtn.disabled = busy;
      cancelBtn.disabled = busy;
    }

    function enterConsentStep(user) {
      authenticatedUser = user;
      accountEmailEl.textContent = user.email || '(sem e-mail)';
      loginStep.hidden = true;
      consentStep.hidden = false;
      errorBox.textContent = '';
      setBusy(false);
    }

    toggleBtn.addEventListener('click', () => {
      isRegister = !isRegister;
      errorBox.textContent = '';
      submitBtn.textContent = isRegister ? 'Criar conta' : 'Entrar';
      toggleBtn.textContent = isRegister ? 'Já tenho conta — Entrar' : 'Primeira vez? Criar conta';
    });

    googleBtn.addEventListener('click', async () => {
      errorBox.textContent = '';
      setBusy(true);
      try {
        const result = await signInWithPopup(auth, new GoogleAuthProvider());
        enterConsentStep(result.user);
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
        enterConsentStep(cred.user);
      } catch (err) {
        errorBox.textContent = friendlyError(err);
        setBusy(false);
      }
    });

    authorizeBtn.addEventListener('click', async () => {
      if (!authenticatedUser) return;
      errorBox.textContent = '';
      setConsentBusy(true);
      try {
        const token = await authenticatedUser.getIdToken(true);
        tokenInput.value = token;
        confirmForm.submit();
      } catch (err) {
        errorBox.textContent = friendlyError(err);
        setConsentBusy(false);
      }
    });

    cancelBtn.addEventListener('click', () => {
      window.location.assign(cancelUrl);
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
  billingRouter?: express.Router;
}) {
  const {
    engine,
    oauth,
    publicBaseUrl,
    allowDevAuth = false,
    firebaseWebConfig,
    billingRouter,
  } = params;
  const app = express();
  app.use(
    express.json({
      limit: '4mb',
      verify: (req, _res, buf) => {
        const rawReq = req as { rawBody?: Buffer };
        if (!rawReq.rawBody) rawReq.rawBody = buf;
      },
    }),
  );
  app.use(express.urlencoded({ extended: false }));
  if (billingRouter) {
    app.use(billingRouter);
  }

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
  app.get('/oauth/authorize', async (req, res) => {
    const clientId = String(req.query.client_id ?? '');
    const redirectUri = String(req.query.redirect_uri ?? '');
    const state = String(req.query.state ?? '');
    const codeChallenge = String(req.query.code_challenge ?? '');
    const codeChallengeMethod = String(req.query.code_challenge_method ?? 'S256');

    let client;
    try {
      client = await oauth.validateAuthorizationRequest({
        clientId,
        redirectUri,
        codeChallenge,
        codeChallengeMethod,
      });
    } catch (err) {
      setOAuthHtmlHeaders(res);
      res.status(400).type('html').send(renderAuthErrorPage((err as Error).message));
      return;
    }

    setOAuthHtmlHeaders(res);

    if (!allowDevAuth && firebaseWebConfig) {
      res.type('html').send(
        renderProductionAuthPage({
          clientId,
          clientName: client.clientName,
          redirectUri,
          state,
          codeChallenge,
          codeChallengeMethod,
          firebaseWebConfig,
        }),
      );
      return;
    }

    const destination = describeRedirectDestination(redirectUri);
    const warningHtml = destination.isRecognizedHost
      ? ''
      : `\n    <div class="warning" role="alert">Não reconhecemos este destino. Só continue se foi você quem iniciou a conexão.</div>`;

    res.type('html').send(`<!doctype html>
<html lang="pt-BR">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width,initial-scale=1" />
  <title>Conectar ao Carteira Educada</title>
  <style>
    body { font-family: system-ui, sans-serif; background:#0D1319; color:#F4F6F8; display:flex; min-height:100vh; align-items:center; justify-content:center; margin:0; padding:24px; }
    .card { background:#131B23; border:1px solid #253240; border-radius:16px; max-width:440px; width:100%; padding:24px; box-sizing:border-box; }
    h1 { font-size:20px; margin:0 0 14px; color:#F7BB32; }
    p { color:#9BA8B6; font-size:14px; line-height:1.5; margin:0 0 14px; }
    p strong { color:#F4F6F8; }
    .app-box { background:#0B1015; border:1px solid #253240; border-radius:12px; padding:12px 14px; margin:0 0 14px; }
    .meta-label { font-size:11px; text-transform:uppercase; letter-spacing:0.04em; color:#6B7987; margin-bottom:2px; }
    .meta-value { font-size:14px; color:#F4F6F8; font-weight:600; margin-bottom:10px; word-break:break-word; }
    .destination { font-size:15px; font-weight:700; color:#F7BB32; word-break:break-word; }
    .warning { background:#2D1A1A; border:1px solid #7F1D1D; color:#FCA5A5; border-radius:10px; padding:10px 12px; font-size:13px; line-height:1.45; margin:0 0 14px; }
    label { display:block; margin-top:14px; font-size:13px; color:#9BA8B6; }
    input { width:100%; box-sizing:border-box; margin-top:6px; padding:10px 12px; border-radius:10px; border:1px solid #253240; background:#0B1015; color:#F4F6F8; }
    button { margin-top:18px; width:100%; padding:12px; border-radius:12px; border:none; background:#F7BB32; color:#0D1319; font-weight:700; cursor:pointer; }
    .footer { margin-top:16px; padding-top:12px; border-top:1px solid #253240; text-align:center; font-size:12px; color:#6B7987; }
    .footer a { color:#F7BB32; text-decoration:none; }
  </style>
</head>
<body>
  <div class="card">
    <h1>Carteira Educada MCP</h1>
    <div class="app-box">
      <div class="meta-label">Nome informado pelo aplicativo</div>
      <div class="meta-value">${escapeHtml(client.clientName)}</div>
      <div class="meta-label">Destino</div>
      <div class="destination">${escapeHtml(destination.label)}</div>
    </div>${warningHtml}
    <p>Ao autorizar, este aplicativo poderá <strong>ler e alterar os dados financeiros do Carteira Educada</strong>. Você poderá desfazer qualquer ação no app. Autorize somente se foi você quem iniciou esta conexão.</p>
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
      <button type="submit">Autorizar</button>
    </form>
    <div class="footer">
      <a href="https://carteiraeducada.web.app/privacidade.html" target="_blank" rel="noopener noreferrer">Política de Privacidade</a>
    </div>
  </div>
</body>
</html>`);
  });

  app.post('/oauth/authorize/confirm', async (req, res) => {
    try {
      const clientId = String(req.body?.client_id ?? '');
      const redirectUri = String(req.body?.redirect_uri ?? '');
      const state = String(req.body?.state ?? '');
      const codeChallenge = String(req.body?.code_challenge ?? '');
      const codeChallengeMethod = String(req.body?.code_challenge_method ?? 'S256');

      await oauth.validateAuthorizationRequest({
        clientId,
        redirectUri,
        codeChallenge,
        codeChallengeMethod,
      });

      const uid = await oauth.resolveUidFromCredential({
        idToken: req.body?.id_token,
        devUid: req.body?.dev_uid,
      });
      const code = await oauth.createAuthorizationCode({
        clientId,
        redirectUri,
        codeChallenge,
        codeChallengeMethod,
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
