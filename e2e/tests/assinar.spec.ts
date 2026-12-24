import {
  BASE_URL,
  STRIPE_URL,
  criarContaEmulador,
  expect,
  lerDocAdmin,
  listarColAdmin,
  passo,
  test,
} from './base';

test('10. Assinar pela página com pagamento de teste', async ({ page }) => {
  const conta = await criarContaEmulador();

  // site/assinar.html exige https://checkout.stripe.com/: reescrevemos só no navegador
  // para apontar ao Stripe fictício local sem tocar em site/ nem na internet.
  await page.route('**/billing/checkout', async (rota) => {
    const response = await rota.fetch();
    const json = (await response.json()) as { url?: string };
    if (typeof json.url === 'string' && json.url.startsWith(`${STRIPE_URL}/`)) {
      json.url = `https://checkout.stripe.com/${json.url.slice(STRIPE_URL.length + 1)}`;
    }
    await rota.fulfill({ response, json });
  });
  await page.route('https://checkout.stripe.com/**', (rota) => {
    const u = new URL(rota.request().url());
    const localUrl = `${STRIPE_URL}${u.pathname}${u.search}`;
    return rota.fulfill({
      status: 200,
      contentType: 'text/html; charset=utf-8',
      body: `<!doctype html><html><body><script>window.location.replace(${JSON.stringify(localUrl)});</script></body></html>`,
    });
  });

  await passo(page, 'Abrir página de assinatura e entrar', async () => {
    await page.goto(`${BASE_URL}/assinar.html`);
    await expect(page.locator('#test-banner')).toBeVisible();
    await page.locator('#email').fill(conta.email);
    await page.locator('#password').fill(conta.senha);
    await page.locator('#login-btn').click();
    await expect(page.locator('#plans-step')).toBeVisible();
    await expect(page.locator('#account-email')).toHaveText(conta.email);
  });

  await passo(page, 'Escolher plano mensal e abrir pagamento de teste', async () => {
    await page.locator('#plan-month').click();
    await page.waitForURL((url) => url.origin === STRIPE_URL && url.pathname.startsWith('/pagar/'));
    await expect(page.getByRole('heading', { name: 'Pagamento de teste' })).toBeVisible();
    await expect(page.getByRole('button', { name: 'Pagar' })).toBeVisible();
  });

  await passo(page, 'Confirmar pagamento e ver plano ativo', async () => {
    await page.getByRole('button', { name: 'Pagar' }).click();
    await page.waitForURL(`${BASE_URL}/assinar.html?status=sucesso`);
    await expect(page.locator('#status-banner')).toBeVisible();
    await expect(page.locator('#plan-status')).toBeVisible();
    await expect(page.locator('#plan-status')).toHaveText(
      /Plano ativo até \d{2}\/\d{2}\/\d{4}\./,
    );
  });

  await passo(page, 'Conferir pagamento no Firestore, idempotência e assinatura inválida', async () => {
    const todos = await listarColAdmin('billingPayments');
    const doUsuario = todos.filter((doc) => doc.fields?.uid?.stringValue === conta.uid);
    expect(doUsuario).toHaveLength(1);
    expect(Number(doUsuario[0].fields?.amountCents?.integerValue)).toBe(990);
    expect(doUsuario[0].fields?.status?.stringValue).toBe('paid');

    const statusAntes = await lerDocAdmin(`users/${conta.uid}/billing/status`);
    const planEndsAtAntes = statusAntes?.fields?.planEndsAt?.stringValue;
    expect(planEndsAtAntes).toBeTruthy();

    const hookRes = await fetch(`${STRIPE_URL}/e2e/ultimo-webhook`);
    expect(hookRes.status).toBe(200);
    const { payload, sig } = (await hookRes.json()) as { payload: string; sig: string };

    const replayRes = await fetch(`${BASE_URL}/billing/webhook`, {
      method: 'POST',
      headers: { 'content-type': 'application/json', 'stripe-signature': sig },
      body: payload,
    });
    expect(replayRes.status).toBe(200);

    const statusDepois = await lerDocAdmin(`users/${conta.uid}/billing/status`);
    expect(statusDepois?.fields?.planEndsAt?.stringValue).toBe(planEndsAtAntes);

    const invalidoRes = await fetch(`${BASE_URL}/billing/webhook`, {
      method: 'POST',
      headers: {
        'content-type': 'application/json',
        'stripe-signature': 't=1,v1=assinatura_invalida',
      },
      body: payload,
    });
    expect(invalidoRes.status).toBe(400);
  });
});
