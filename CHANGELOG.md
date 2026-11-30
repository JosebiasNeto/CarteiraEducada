# Changelog

Formato baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/), com [versionamento semântico](https://semver.org/lang/pt-BR/).

## [Não lançado]

### Adicionado

- `docs/ESTRATEGIA.md`: proposta de valor, fluxo das cinco abas, ciclo do mês, modelo de dados, cartão e parcelados, arquitetura, backup, monetização, escopo do MVP, riscos e perguntas para o Neto.
- Versão 2 da estratégia: aprendizados da planilha "Carteira Educada 2026", fechamento do mês com ajuste sugerido, despesas "pagas no cartão X", itens não previstos e "Adicionar rendimento".
- Decisões pendentes D12 (reserva de emergência), D13 (o que o fechamento confere), D14 (fatura parcial) e D15 (reabrir mês).

### Alterado

- Decisões definitivas do Neto na estratégia, no `ROADMAP.md` e no `AGENTS.md`:
  - a fatura conta no mês em que é paga, na data escolhida pelo usuário (substitui a regra do mês em que fecha; o dia de fechamento saiu do modelo);
  - cada cartão e cada despesa tem o seu dia;
  - sobra e déficit vão para o investimento, com fechamento do mês;
  - itens anuais entram inteiros no mês (saiu a provisão em 1/12);
  - investimento com valor inicial nas Configurações (saem os vários investimentos, os movimentos próprios e o saldo informado na aba);
  - app pago direto, sem teste grátis e sem compras no app (saiu a alternativa freemium).
- `AGENTS.md`: "Visão do projeto" reescrita com as cinco abas.
- `ROADMAP.md`: fases e escopo do MVP atualizados; decisões separadas em definitivas e pendentes.
- Android e iOS: identificador provisório único `com.example.carteiraeducada` (o definitivo segue pendente, D9).

## [0.1.0] - 2026-11-30

### Adicionado

- Projeto Flutter `carteira_educada` (org `br.com.carteiraeducada`) para iOS e Android.
- Repositório git local, com o `.gitignore` padrão do Flutter.
- `AGENTS.md`, `CLAUDE.md`, `ROADMAP.md` e `CHANGELOG.md`.

### Alterado

- `pubspec.yaml`: versão `0.1.0+1` e descrição do app.
- iOS: removido o `DEVELOPMENT_TEAM` que o `flutter create` preencheu automaticamente.
