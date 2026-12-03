# Carteira Educada — Regras do Projeto

Vale para qualquer IA (Claude Code, Antigravity, Cursor). **Responda sempre em português.**

## Regras obrigatórias

- **Não faça sem aprovação do Neto:** `git push`, criação de repositório remoto, deploy, publicação (lojas, TestFlight, faixas de teste, OTA) ou exclusões (arquivos, branches, dados, recursos).
- Estas regras prevalecem sobre a regra de "entrega completa" do workspace (`../AGENTS.md`), que manda fazer push e deploy automaticamente.
- Commit local só com os arquivos que você mudou na entrega. WIP de outra sessão, IA ou do Neto fica de fora.

## Visão do projeto

App de organização financeira mensal, baseado na planilha **Carteira Educada**. O usuário monta um **mês base** (receitas e despesas recorrentes e **cartões, sem limite de quantidade**, cada um com meta), o app gera cada mês, e o usuário confirma o que aconteceu e **fecha o mês**.

### As 5 abas

1. **Início:** metas dos cartões no topo (barra geral e uma por cartão), resumo do mês (receitas, despesas e saldo), investimento, pendências e fechamento do mês.
2. **Receitas:** receitas do mês, inclusive saques do investimento e itens não previstos.
3. **Despesas:** faturas, contas, depósitos no investimento e itens não previstos.
4. **Investimentos:** o saldo único **"Investimento"**, previsão do mês, extrato e botão **"Adicionar rendimento"**.
5. **Configurações:** mês base, cartões, itens anuais, **valor investido inicial**, **relatórios** e backup.

### Regras de negócio definidas pelo Neto

- A fatura do cartão é **um pagamento como qualquer outro**: paga 1 vez no mês, na data que o usuário escolhe, e **conta no mês em que é paga**. Não há lógica de fechamento da fatura.
- **Cada cartão e cada despesa tem o seu próprio dia.**
- Toda **sobra** do mês vai para o investimento e todo **déficit** sai dele. Se algo não bate, o app **não deixa fechar o mês** e sugere uma **receita ou despesa extra de ajuste**.
- Itens anuais entram **inteiros** no mês deles.
- Existe **um saldo único chamado "Investimento"**. **Não existe "reserva de emergência"** no app.
- O valor investido inicial fica nas Configurações. Depois, o investimento só muda por receitas e despesas (sobra/déficit, depósitos/saques) e por "Adicionar rendimento".
- **Perda no investimento entra como despesa extra** no mês (não existe rendimento negativo).
- **Fatura abaixo da meta vale o valor real**; a diferença vira sobra para investir.
- **Todo mês pode ser editado**, inclusive passados, futuros e fechados. A pessoa pode programar receitas e despesas futuras; um mês futuro editado passa a ser gravado. Editar um mês fechado o reabre (e os fechados depois dele).
- **O app é o mais livre possível.** Só existem **travas lógicas** (ex.: o mês não fecha se o saldo não bate, e o app sugere o ajuste; mês futuro não fecha; o mês anterior precisa estar fechado). Pendências são aviso, não trava. Não crie regras como "reabrir só o último mês" ou "mês futuro só leitura".
- **Relatórios:** cada um é uma estrutura completa e isolada do app, e as abas mostram o ativo. Importar **sempre cria um relatório novo**; relatórios nunca se mesclam. Qualquer relatório pode ser excluído, inclusive o padrão. Se era o ativo, outro passa a ser. Excluir o **único** apaga todos os dados do app: exige um aviso forte e confirmação, e deixa um "Relatório padrão" novo e vazio. O app nunca fica sem relatório.
- App **pago direto** (~R$ 19,90) na Play Store e na App Store, **sem teste grátis e sem compras no app**.

### Regras vindas da planilha

- O status confirmado/pago **não filtra a soma**; "não ocorreu" fica fora.
- Saldo do mês = receitas − despesas.
- Despesa marcada como **"paga no cartão X"** é detalhe da fatura e **não soma de novo** no caixa.
- Antes de ter o valor real, a fatura vale a meta. O total das faturas é calculado, não é um lançamento extra.
- O conjunto de cartões (apelido e final) pode mudar durante o ano.
- O mês aceita itens avulsos **sem alterar o mês base**.

Detalhes, decisão ainda pendente (D9) e escopo do MVP: `docs/ESTRATEGIA.md` e `ROADMAP.md`.

## Stack

- Flutter (Dart), somente **iOS e Android**.
- **100% offline:** sem Firebase, sem backend, sem web, sem chamadas de rede. Não adicione dependência que exija internet (analytics, anúncios, crash report remoto, fontes baixadas em tempo de execução) nem a permissão `INTERNET` no manifest de release (os manifests de debug e profile a usam para o tooling do Flutter).
- **Estado: signals, igual ao dpa** (D1). Pacote `signals` (`^6.0.2`), importado como `package:signals/signals_flutter.dart`. Stores são classes simples em `lib/features/<aba>/store/` com campos `Signal<T>`, `computed(...)` e `effect(...)`; assinam os `watch()` do Drift em `startListening()` e cancelam em `dispose()`. Widgets leem com `Watch((context) { ... })` e só chamam métodos da store. Injeção de dependência com `GetIt` em `lib/app/setup.dart`. **Proibido:** Riverpod, Provider, Bloc e `ChangeNotifier` para estado global.
- **Banco local: Drift (SQLite)** (D2), em `lib/data/db/`. Depois de mudar tabelas, rode `dart run build_runner build --force-jit` e versione o `*.g.dart` gerado.
- Pacote Dart: `carteira_educada`.
- Identificador **provisório** no Android e no iOS: `com.example.carteiraeducada`. O definitivo está pendente (D9, ainda sem domínio). Não publique com o provisório nem escolha outro sem o Neto.

## Convenções

- Código (identificadores) em inglês. Textos da interface, documentação e commits em português.
- Interface em pt-BR, valores em reais (R$) e datas no formato brasileiro.
- Dinheiro é sempre **inteiro em centavos**, nunca `double`. Todo campo de valor usa o `MoneyField`.
- Regras de cálculo (totais, fatura vs. meta, saldo, fechamento do mês) ficam em Dart puro em `lib/domain/rules/`, sem Flutter e sem Drift, separadas dos widgets e cobertas por testes em `test/domain/`.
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
