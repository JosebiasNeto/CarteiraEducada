# Pagamentos do plano (Stripe)

Estado (2026-12-28): **publicado, com a contagem de uso ligada e a cobrança desligada** (D38). A API `secretmanager.googleapis.com` foi habilitada no projeto `carteiraeducada` em 2026-12-28, mas as variáveis/segredos da Stripe ainda não foram cadastrados. As variáveis de produção sem segredo ficam em `mcp-server/.env.carteiraeducada`. Sem as chaves da Stripe, `/billing/config` responde `enabled: false`, as páginas dizem que a cobrança não começou e nada é bloqueado. Os passos restantes dependem da conta real da Stripe (chaves restrita `rk_` e webhook) e dos dados legais do vendedor em `site/termos.html`.

## Como funciona

1. A pessoa entra em `assinar.html` com a conta do app e escolhe o plano.
2. O servidor cria uma sessão do Stripe Checkout com o valor de `mcp-server/src/billing/plans.ts`.
3. A Stripe confirma em `POST /billing/webhook` (assinado). Só `payment_status: paid` libera; o Pix chega depois, em `checkout.session.async_payment_succeeded`.
4. Os dias somam em `users/{uid}/billing/status.planEndsAt`, e o pagamento fica em `billingPayments/{paymentIntentId}`. Pagar durante o período grátis não faz perder os dias grátis.
5. Reembolso **total** no painel da Stripe desconta os dias. Reembolso parcial não muda o plano.
6. Contestação (`charge.dispute.*`) também desconta os dias. Se ela for ganha ou encerrada sem perda, os dias voltam. No Pix não há como contestar a decisão.
7. O webhook busca de novo a sessão e a contestação na Stripe antes de agir, não libera cobrança já reembolsada, registra a contestada sem liberar os dias e ignora vendas de outros produtos da mesma conta (`metadata.app`).
8. `GET /billing/status`, com login, devolve a validade do plano. A página mostra a data e, depois da compra, só diz "Pagamento confirmado" quando a validade aumenta.

## Variáveis do servidor

| Variável | Efeito |
|---|---|
| `STRIPE_SECRET_KEY` e `STRIPE_WEBHOOK_SECRET` | Ligam a cobrança (as duas são necessárias). Nunca vão para o git nem para o chat |
| `BILLING_ALLOW_TEST_MODE=true` | Aceita chave de teste no servidor publicado. Sem ela, chave de teste publicada conta como desligada |
| `USAGE_METERING=true` | Conta os períodos de uso |
| `PLAN_ENFORCEMENT=true` | Bloqueia a gravação sem plano a partir do 3º período (exige `USAGE_METERING`) |

## Ordem de ativação (cada passo precisa do ok do Neto)

1. Conta na Stripe, com o Pix ativado nas formas de pagamento.
2. Testar no Mac, numa sandbox da Stripe, com a Stripe CLI.
3. Criar uma chave restrita (`rk_`), só com escrita em Checkout Sessions e leitura de PaymentIntents, Charges e Disputes (conferir na sandbox se bastam), e não usar a chave completa (`sk_`). Guardar as duas chaves no Secret Manager e ligá-las à função `mcpApi` (`secrets` em `src/index.ts`).
4. No painel, criar o webhook para `https://carteiraeducada.web.app/billing/webhook` com os eventos `checkout.session.completed`, `checkout.session.async_payment_succeeded`, `charge.refunded`, `charge.dispute.created`, `charge.dispute.funds_withdrawn`, `charge.dispute.funds_reinstated` e `charge.dispute.closed`.
5. Completar os termos com nome, CPF ou CNPJ e endereço de quem vende, exigidos na venda pela internet.
6. Trocar pelas chaves reais, fazer uma compra e um reembolso de verdade.
7. Só depois, `PLAN_ENFORCEMENT=true`.

## Testado na sandbox da Stripe (22/12/2026)

Servidor local, com dados em memória e eventos enviados pela própria Stripe (`stripe listen`):

- compra com cartão (30 dias e 1 ano) e com Pix simulado: plano liberado;
- mesmo evento enviado duas vezes: dias somados uma vez só;
- reembolso total: dias descontados;
- contestação aberta junto com a compra: plano não liberado; contestação ganha: 30 dias liberados uma vez só.

Os pagamentos foram confirmados pela Stripe CLI. A página da Stripe abriu com valor, cartão e Pix certos, mas a compra não foi concluída clicando nela.

## Ainda não testado

- Conta real da Stripe, inclusive se o Pix está liberado nela.
- Chave restrita (`rk_`): se as permissões listadas acima bastam.
- Pix pago depois de a página fechar (`checkout.session.async_payment_succeeded`) e contestação aberta dias depois da compra: só em testes automáticos.
- Página de login e compra contra o Firebase publicado.
