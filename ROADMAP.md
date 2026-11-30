# Roadmap — Carteira Educada

App Flutter 100% offline (iOS e Android), pago, por cerca de R$ 19,90. Organização financeira mensal a partir de um **mês base**, em cinco abas: Início, Receitas, Despesas, Investimentos e Configurações.

Estratégia de produto e arquitetura: [`docs/ESTRATEGIA.md`](docs/ESTRATEGIA.md).

Legenda: `[ ]` a fazer · `[x]` feito · 🔶 **decisão em aberto** · 🟦 **proposta** (recomendada em `docs/ESTRATEGIA.md`, aguarda o OK do Neto) · ✅ decidida

## Fase 0 — Setup (0.1.0)

- [x] Projeto Flutter para iOS e Android, git local e documentação inicial

## Fase 1 — Estratégia, decisões e modelagem

- [x] Estratégia de produto e arquitetura (`docs/ESTRATEGIA.md`)
- [ ] Neto responder às perguntas da seção 13 da estratégia e aprovar (ou trocar) as propostas D1 a D8
- [ ] Revisar a planilha Carteira Educada e conferir campos e fórmulas com a estratégia
- [ ] Atualizar a "Visão do projeto" do `AGENTS.md` para as cinco abas (hoje ela descreve só cartões e metas)

## Fase 2 — Fundação (domínio e banco)

- [ ] `Money` (centavos) e `MonthKey` (`yyyymm`), com formatação em R$ e pt-BR
- [ ] Regras em Dart puro, com testes: geração do mês, estados dos lançamentos, propagação de edições do mês base, resumo do mês, ciclo da fatura e saldo de investimento
- [ ] Banco local (D2) com o esquema v1, repositórios, geração idempotente do mês e teste de migração
- [ ] Gerenciamento de estado (D1) e shell com as 5 abas e o seletor de mês

## Fase 3 — MVP das cinco abas

- [ ] **Onboarding:** receitas fixas, despesas fixas, cartões, investimentos e anuais
- [ ] **Configurações:** mês base com vigência ("aplicar a partir de"), cartões (1 a 5, fechamento, vencimento e meta), itens anuais e investimentos
- [ ] **Receitas:** confirmar, ajustar, alterar o previsto, "não ocorreu" e receita avulsa
- [ ] **Despesas:** contas com o mesmo fluxo; faturas com meta, atualização do total e "+ Somar compra"
- [ ] **Investimentos:** total investido, movimentos previstos, confirmação e "Atualizar saldo"
- [ ] **Início:** resumo do mês, barras fatura vs. meta, pendências e navegação entre passado e projeção
- [ ] Virada de mês automática e geração dos meses sem uso

Pronto quando o usuário configura o mês base, confirma o mês e acompanha as metas em modo avião, sem perder dados ao fechar o app.

## Fase 4 — Segurança dos dados

- [ ] **Backup** em JSON pela folha de compartilhamento do sistema e **restauração** com backup automático antes
- [ ] Lembrete de backup (mais de 30 dias)
- [ ] Testar a migração de dados entre versões do app

## Fase 5 — Publicação nas lojas

Todo envio depende de aprovação do Neto.

- [ ] Nome, ícone, splash e identidade visual
- [ ] Definir os identificadores finais do app (D9)
- [ ] Contas de desenvolvedor (Google Play e Apple), contratos de apps pagos, dados fiscais e bancários e inscrição nos programas de comissão reduzida
- [ ] Assinatura: keystore Android e time Apple (o projeto está sem `DEVELOPMENT_TEAM`)
- [ ] Política de privacidade e formulários de dados das lojas ("nenhum dado coletado")
- [ ] Capturas de tela, textos da ficha e preço
- [ ] Testes fechados (TestFlight e faixa de teste do Play) e envio para revisão

## Fase 6 — Pós-MVP

- [ ] Compromissos parcelados por cartão (v1.1)
- [ ] Notificações locais (fechamento do cartão, itens a confirmar)
- [ ] Exportação CSV e relatório anual
- [ ] Bloqueio com biometria ou PIN
- [ ] Provisão de itens anuais (1/12 por mês)
- [ ] Categorias e compras detalhadas na fatura
- [ ] Widget na tela inicial

## Decisões

| ID | Decisão | Status | Proposta / opções | Prazo |
|----|---------|--------|-------------------|-------|
| D1 | Gerenciamento de estado | 🟦 proposta | **Riverpod** (`flutter_riverpod`, sem codegen no início). Alternativas: `ValueNotifier`, Provider, Bloc | antes da Fase 2 |
| D2 | Banco local | 🟦 proposta | **Drift (SQLite)**, por ser relacional, com transações, consultas reativas e migrações testáveis. Alternativas: `sqflite`, Hive CE | antes da Fase 2 |
| D3 | Mês e fatura | 🟦 proposta | Mês-calendário. Fechamento **por cartão**. A fatura conta no mês em que **fecha**. Alternativa: no mês em que vence (perguntas 1 e 2) | antes da modelagem |
| D4 | Compras parceladas | 🟦 proposta | **Fora do MVP**: o usuário informa o total da fatura. Na v1.1, "compromissos parcelados" só para mostrar quanto da meta já está comprometido | antes da modelagem |
| D5 | Virada de mês | 🟦 proposta | **Automática**: o app abre no mês atual, gera os meses sem uso e avisa sobre pendências do mês anterior | Fase 3 |
| D6 | Mudanças no mês base | 🟦 proposta | Valem **a partir do mês escolhido** (padrão: o atual), com vigência. Os meses passados nunca mudam. Nos meses já gerados, só mudam os itens ainda previstos e não alterados | antes da modelagem |
| D7 | Modelo de venda | 🟦 proposta | **Pago na loja**, sem compras no app. Freemium com desbloqueio único fica como alternativa futura | antes da Fase 5 |
| D8 | Formato de backup e exportação | 🟦 proposta | **JSON completo**, sem criptografia, pela folha de compartilhamento. CSV no pós-MVP | Fase 4 |
| D9 | Identificadores do app | 🔶 aberta | Hoje: Android `br.com.carteiraeducada.carteira_educada`, iOS `br.com.carteiraeducada.carteiraEducada`. Depende de o Neto ser dono do domínio. Não podem mudar depois de publicar | antes do primeiro envio |
| D10 | Sobra do mês | 🔶 aberta | Cada mês independente (proposta para o MVP) ou saldo acumulado entre meses (pergunta 3) | antes da modelagem |
| D11 | Itens anuais | 🔶 aberta | Inteiros no mês (proposta para o MVP) ou também provisionados em 1/12 por mês (pergunta 4) | antes da modelagem |
