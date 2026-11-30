# Changelog

Formato baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/), com [versionamento semântico](https://semver.org/lang/pt-BR/).

## [Não lançado]

## [0.2.0] - 2026-11-30

Primeira fatia do MVP: fundação de domínio, banco, estado e as 5 abas.

### Adicionado

- Estrutura de pastas da estratégia: `app/`, `core/`, `domain/`, `data/` e `features/` (Início, Receitas, Despesas, Investimentos, Configurações e `shared`).
- `core/`: dinheiro em centavos inteiros (formatação e leitura em R$) e `MonthKey` (`yyyymm`, navegação e dias 29–31).
- `domain/rules/` em Dart puro: geração do mês (mês base + anuais + cartões), reconciliação de edições do mês base só nos lançamentos intocados, estados dos lançamentos, resumo do mês (despesa paga no cartão não duplica; fatura vale o real ou a meta), saldo do investimento e extrato, fechamento com travas lógicas e ajuste sugerido, reabertura em cascata e limite de 5 cartões.
- Banco Drift (esquema v1): mês base, itens anuais, cartões, meses, lançamentos, movimentos do investimento e configurações. Repositório com transações, geração idempotente e projeção editável (a primeira edição grava o mês).
- Estado com signals e GetIt, no padrão do dpa: `BaseStore`, `InvestmentStore` e `MonthStore`.
- App em pt-BR com `NavigationBar` de 5 abas. Início abre no mês atual, com setas para meses anteriores e posteriores, resumo, cartões (meta, real e saldo), investimento e fechar/reabrir mês. Receitas e Despesas com confirmar, ajustar, alterar o previsto, "não ocorreu", desfazer e avulsos. Fatura com total real e "+ Somar compra". Investimentos com saldo, previsão, extrato e "Adicionar rendimento". Configurações com receitas e despesas fixas, cartões, anuais, valor investido inicial e primeiro mês.
- 49 testes: domínio, repositório com banco em memória, stores e widget tests (abas, navegação entre meses, confirmar receita, fechar e ajuste sugerido).
- `docs/ESTRATEGIA.md`: proposta de valor, fluxo das cinco abas, ciclo do mês, modelo de dados, cartão e parcelados, arquitetura, backup, monetização, escopo do MVP, riscos e perguntas para o Neto.
- Versão 2 da estratégia: aprendizados da planilha "Carteira Educada 2026", fechamento do mês com ajuste sugerido, despesas "pagas no cartão X", itens não previstos e "Adicionar rendimento".
- Estratégia v3: decisões D1, D2 e D12 a D15 incorporadas (abertas na v2 como reserva de emergência, o que o fechamento confere, fatura parcial e reabrir mês).
- Dependências: `drift`, `drift_flutter`, `path_provider`, `signals`, `get_it`, `flutter_localizations`; dev: `drift_dev` e `build_runner`. Nenhuma usa a rede em tempo de execução.

### Alterado

- Decisões finais do Neto na estratégia, no `ROADMAP.md` e no `AGENTS.md`:
  - D1: estado com **signals**, igual ao dpa (substitui a proposta de Riverpod);
  - D2: **Drift** confirmado como banco local;
  - D12: saldo único chamado **"Investimento"**; não existe reserva de emergência;
  - D13: fechamento só com travas lógicas; **perda no investimento entra como despesa extra**;
  - D14: **fatura abaixo da meta vale o real**, e a diferença vira sobra;
  - D15: **todo mês é editável** (passados, futuros e fechados); saem "reabrir só o último mês" e "mês futuro como projeção não editável".
- `pubspec.yaml`: versão `0.2.0+2`.
- Decisões definitivas anteriores do Neto na estratégia, no `ROADMAP.md` e no `AGENTS.md`:
  - a fatura conta no mês em que é paga, na data escolhida pelo usuário (substitui a regra do mês em que fecha; o dia de fechamento saiu do modelo);
  - cada cartão e cada despesa tem o seu dia;
  - sobra e déficit vão para o investimento, com fechamento do mês;
  - itens anuais entram inteiros no mês (saiu a provisão em 1/12);
  - investimento com valor inicial nas Configurações (saem os vários investimentos, os movimentos próprios e o saldo informado na aba);
  - app pago direto, sem teste grátis e sem compras no app (saiu a alternativa freemium).
- `AGENTS.md`: "Visão do projeto" reescrita com as cinco abas.
- `ROADMAP.md`: fases e escopo do MVP atualizados; decisões separadas em definitivas e pendentes.
- Android e iOS: identificador provisório único `com.example.carteiraeducada` (o definitivo segue pendente, D9).

### Removido

- App e teste de contador do `flutter create`.

## [0.1.0] - 2026-11-30

### Adicionado

- Projeto Flutter `carteira_educada` (org `br.com.carteiraeducada`) para iOS e Android.
- Repositório git local, com o `.gitignore` padrão do Flutter.
- `AGENTS.md`, `CLAUDE.md`, `ROADMAP.md` e `CHANGELOG.md`.

### Alterado

- `pubspec.yaml`: versão `0.1.0+1` e descrição do app.
- iOS: removido o `DEVELOPMENT_TEAM` que o `flutter create` preencheu automaticamente.
