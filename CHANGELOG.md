# Changelog

Formato baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/), com [versionamento semântico](https://semver.org/lang/pt-BR/).

## [Não lançado]

### Adicionado

- `docs/ESTRATEGIA.md`: proposta de valor, fluxo das cinco abas, ciclo do mês (mês base, anuais, estados e propagação de edições), modelo de dados, cartão e parcelados, arquitetura, backup, monetização, escopo do MVP, riscos e perguntas para o Neto.

### Alterado

- `ROADMAP.md`: fases reorganizadas para a visão de cinco abas (Início, Receitas, Despesas, Investimentos e Configurações). As decisões D1 a D8 passaram a ter propostas, que aguardam o OK do Neto. Novas decisões em aberto: D10 (sobra do mês) e D11 (itens anuais).

## [0.1.0] - 2026-11-30

### Adicionado

- Projeto Flutter `carteira_educada` (org `br.com.carteiraeducada`) para iOS e Android.
- Repositório git local, com o `.gitignore` padrão do Flutter.
- `AGENTS.md`, `CLAUDE.md`, `ROADMAP.md` e `CHANGELOG.md`.

### Alterado

- `pubspec.yaml`: versão `0.1.0+1` e descrição do app.
- iOS: removido o `DEVELOPMENT_TEAM` que o `flutter create` preencheu automaticamente.
