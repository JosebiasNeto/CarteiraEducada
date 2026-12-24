import { createHash, randomBytes } from 'node:crypto';
import { createServer } from 'node:http';
import { BASE_URL, criarContaEmulador, expect, passo, test } from './base';

const REDIRECT_URI = 'http://127.0.0.1:8789/cb';

function gerarPkce(): { verifier: string; challenge: string } {
  const verifier = randomBytes(32).toString('base64url');
  const challenge = createHash('sha256').update(verifier).digest('base64url');
  return { verifier, challenge };
}

let fechar = () => {};
test.afterEach(() => fechar());

test('8. Conectar a IA: autorizar e recusar o acesso', async ({ page }) => {
  const conta = await criarContaEmulador();
  const { verifier, challenge } = gerarPkce();
  const state = randomBytes(12).toString('hex');

  const regRes = await fetch(`${BASE_URL}/oauth/register`, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({
      client_name: 'Assistente E2E',
      redirect_uris: [REDIRECT_URI],
    }),
  });
  expect(regRes.status).toBe(201);
  const { client_id: clientId } = (await regRes.json()) as { client_id: string };

  // Faz o papel do app de IA. É um servidor de verdade porque a rota do Playwright não vê redirecionamentos.
  const retornoServidor = createServer((_req, res) => {
    res.writeHead(200, { 'content-type': 'text/html; charset=utf-8' });
    res.end('<!doctype html><html lang="pt-BR"><body>Retorno recebido</body></html>');
  });
  await new Promise<void>((ok) => retornoServidor.listen(8789, '127.0.0.1', ok));
  fechar = () => retornoServidor.close();

  const authUrl =
    `${BASE_URL}/oauth/authorize?` +
    new URLSearchParams({
      response_type: 'code',
      client_id: clientId,
      redirect_uri: REDIRECT_URI,
      state,
      code_challenge: challenge,
      code_challenge_method: 'S256',
    }).toString();

  await passo(page, 'Abrir tela de autorização e conferir cliente e destino', async () => {
    await page.goto(authUrl);
    await expect(page.getByText('Assistente E2E')).toBeVisible();
    await expect(page.getByText('um aplicativo neste computador').first()).toBeVisible();
  });

  await passo(page, 'Entrar e recusar acesso', async () => {
    await page.locator('#email').fill(conta.email);
    await page.locator('#password').fill(conta.senha);
    await page.locator('#submit-btn').click();
    await expect(page.locator('#consent-step')).toBeVisible();
    await page.locator('#cancel-btn').click();
    await page.waitForURL((url) => url.origin + url.pathname === REDIRECT_URI);
    const retorno = new URL(page.url());
    expect(retorno.searchParams.get('error')).toBe('access_denied');
    expect(retorno.searchParams.get('state')).toBe(state);
    expect(retorno.searchParams.get('code')).toBeNull();
  });

  let code = '';
  await passo(page, 'Entrar novamente e autorizar acesso', async () => {
    await page.goto(authUrl);
    await page.locator('#email').fill(conta.email);
    await page.locator('#password').fill(conta.senha);
    await page.locator('#submit-btn').click();
    await expect(page.locator('#consent-step')).toBeVisible();
    await page.locator('#authorize-btn').click();
    await page.waitForURL((url) => url.origin + url.pathname === REDIRECT_URI);
    const retorno = new URL(page.url());
    expect(retorno.searchParams.get('state')).toBe(state);
    code = retorno.searchParams.get('code') ?? '';
    expect(code.length).toBeGreaterThan(0);
  });

  await passo(page, 'Trocar code por token e validar /mcp e reuso', async () => {
    const tokenRes = await fetch(`${BASE_URL}/oauth/token`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({
        grant_type: 'authorization_code',
        code,
        client_id: clientId,
        redirect_uri: REDIRECT_URI,
        code_verifier: verifier,
      }),
    });
    expect(tokenRes.status).toBe(200);
    const { access_token: accessToken } = (await tokenRes.json()) as { access_token: string };
    expect(accessToken.length).toBeGreaterThan(0);

    const mcpRes = await fetch(`${BASE_URL}/mcp`, {
      method: 'POST',
      headers: {
        authorization: `Bearer ${accessToken}`,
        'content-type': 'application/json',
        accept: 'application/json, text/event-stream',
      },
      body: JSON.stringify({ jsonrpc: '2.0', id: 1, method: 'tools/list', params: {} }),
    });
    expect(mcpRes.status).toBe(200);
    const mcpText = await mcpRes.text();
    expect(mcpText).toContain('get_financial_overview');
    expect(mcpText).toContain('upsert_month_entry');

    const reuseRes = await fetch(`${BASE_URL}/oauth/token`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({
        grant_type: 'authorization_code',
        code,
        client_id: clientId,
        redirect_uri: REDIRECT_URI,
        code_verifier: verifier,
      }),
    });
    expect(reuseRes.status).toBe(400);

    const unauthRes = await fetch(`${BASE_URL}/mcp`, {
      method: 'POST',
      headers: {
        'content-type': 'application/json',
        accept: 'application/json, text/event-stream',
      },
      body: JSON.stringify({ jsonrpc: '2.0', id: 2, method: 'tools/list', params: {} }),
    });
    expect(unauthRes.status).toBe(401);
  });
});
