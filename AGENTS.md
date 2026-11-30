# Carteira Educada — Regras do Projeto

Vale para qualquer IA (Claude Code, Antigravity, Cursor). **Responda sempre em português.**

## Regras obrigatórias

- **Não faça sem aprovação do Neto:** `git push`, criação de repositório remoto, deploy, publicação (lojas, TestFlight, faixas de teste, OTA) ou exclusões (arquivos, branches, dados, recursos).
- Estas regras prevalecem sobre a regra de "entrega completa" do workspace (`../AGENTS.md`), que manda fazer push e deploy automaticamente.
- Commit local só com os arquivos que você mudou na entrega. WIP de outra sessão, IA ou do Neto fica de fora.

## Visão do projeto

App para organizar o uso dos cartões de crédito, baseado na planilha **Carteira Educada**:

- Um **mês-base** com receitas fixas, gastos fixos e uma **meta por cartão de crédito** (de 1 a 5 cartões).
- Durante o mês, o usuário lança os gastos em cada cartão.
- O app compara a **fatura com a meta** de cada cartão e ajuda o usuário a se organizar.

Produto pago, vendido na Play Store e na App Store por cerca de **R$ 19,90**.

## Stack

- Flutter (Dart), somente **iOS e Android**.
- **100% offline:** sem Firebase, sem backend, sem web, sem chamadas de rede. Não adicione dependência que exija internet (analytics, anúncios, crash report remoto, fontes baixadas em tempo de execução) nem a permissão `INTERNET` no manifest de release (os manifests de debug e profile a usam para o tooling do Flutter).
- Gerenciamento de estado e banco local: **em aberto** (veja o `ROADMAP.md`). Não escolha sem o Neto.
- Pacote Dart: `carteira_educada`.

## Convenções

- Código (identificadores) em inglês. Textos da interface, documentação e commits em português.
- Interface em pt-BR, valores em reais (R$) e datas no formato brasileiro.
- Dinheiro é sempre **inteiro em centavos**, nunca `double`.
- Regras de cálculo (totais, fatura vs. meta, saldo) ficam em Dart puro, separadas dos widgets e cobertas por testes.
- Arquivos em `snake_case`, classes em `PascalCase`. Lints de `flutter_lints`.
- Commits no padrão Conventional Commits.
- Atualize o `CHANGELOG.md` a cada entrega e o `ROADMAP.md` quando o escopo ou uma decisão mudar.

## Validação

Antes de qualquer commit, os dois precisam passar:

```bash
flutter analyze
flutter test
```

Se `flutter` não estiver no PATH: `export PATH="$HOME/src/flutter/bin:$PATH"`.
