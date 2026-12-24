# Testes E2E locais

Suíte com 14 fluxos do Carteira Educada (12 no app Flutter e 2 na web com Playwright).

## Como rodar

```bash
./scripts/e2e-local.sh       # roda web e depois app
./scripts/e2e-local.sh web   # só Playwright (fluxos 8 e 10)
./scripts/e2e-local.sh app   # só Flutter integration_test (simulador qa-e2e-iphone)
```

Para gravar imagens, vídeos e `resultado.json`, defina `QUALIDADE_PASTA=/caminho/da/pasta` antes de rodar.
Se `../scripts/evidencias_ios.py` existir, o script sobe o auxiliar na porta `8799` e junta o relatório do app com o do Playwright.

## O que é fictício

- **Emuladores Firebase** (`firebase.e2e.json`): Auth (`9099`), Firestore (`8080`) e Functions (`5101`) com `--project carteiraeducada`, sem UI e sem tocar em produção.
- **Functions isoladas**: montadas em `.worktrees/e2e/functions` com `.env` fictício (sem `STRIPE_*` e sem `DATA_KEK_NAME`).
- **Servidor MCP e Stripe de mentira** (`mcp-server/e2e/servidor.ts`): portas `8787` (MCP + `site/`) e `8788` (checkout/webhook Stripe assinado com segredo fictício).
- **Contas de teste**: criadas por teste no emulador com e-mail `e2e+<hex>@example.com`.
- **Cópia do app**: o teste do app roda em `.worktrees/e2e/app` para não alterar `ios/` nem `ios/Podfile.lock`.
- **Web**: tráfego de Auth vai para `127.0.0.1:9099` e outros hosts externos (exceto `www.gstatic.com` e fontes) são bloqueados.

Pré-requisitos: Java 21, Firebase CLI, Node 22, Flutter e Xcode/simulador (no app), Google Chrome e dependências Playwright (em `e2e/node_modules` ou `../tarecco/e2e/node_modules`).
