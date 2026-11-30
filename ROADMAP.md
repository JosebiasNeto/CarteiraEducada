# Roadmap — Carteira Educada

App Flutter 100% offline (iOS e Android), pago, por cerca de R$ 19,90.

Legenda: `[ ]` a fazer · `[x]` feito · 🔶 **decisão em aberto**

## Fase 0 — Setup (0.1.0)

- [x] Projeto Flutter para iOS e Android, git local e documentação inicial

## Fase 1 — Decisões e modelagem

- [ ] Revisar a planilha Carteira Educada e documentar campos e fórmulas (o setup foi feito só com a descrição do produto, sem a planilha)
- [ ] Fechar as decisões D1 a D4
- [ ] Modelar os dados: mês-base, receita fixa, gasto fixo, cartão, meta, lançamento e mês
- [ ] Implementar e testar as regras de cálculo em Dart puro

## Fase 2 — MVP

- [ ] **Cartões e metas:** cadastrar e editar de 1 a 5 cartões, cada um com sua meta
- [ ] **Mês-base:** receitas fixas e gastos fixos
- [ ] **Lançamentos na fatura:** adicionar, editar e excluir gastos por cartão
- [ ] **Painel do mês:** fatura vs. meta por cartão (valor usado, restante ou excedido) e resumo de receitas, gastos fixos e faturas
- [ ] Persistência local

Pronto quando o usuário consegue configurar o mês-base, lançar gastos e acompanhar as metas em modo avião, sem perder dados ao fechar o app.

## Fase 3 — Ciclo mensal

- [ ] **Virada de mês:** abrir o novo mês a partir do mês-base
- [ ] **Histórico:** consultar meses anteriores e comparar fatura com a meta da época

## Fase 4 — Segurança dos dados

- [ ] **Backup local** e restauração por arquivo
- [ ] **Exportação** dos dados (formato em D8)
- [ ] Testar a migração de dados entre versões do app

## Fase 5 — Publicação nas lojas

Todo envio depende de aprovação do Neto.

- [ ] Nome, ícone, splash e identidade visual
- [ ] Definir os identificadores finais do app (D9)
- [ ] Contas de desenvolvedor (Google Play e Apple), contratos pagos e dados fiscais e bancários
- [ ] Assinatura: keystore Android e time Apple (o projeto está sem `DEVELOPMENT_TEAM`)
- [ ] Política de privacidade e formulários de dados das lojas
- [ ] Capturas de tela, textos da ficha e preço
- [ ] Testes fechados (TestFlight e faixa de teste do Play) e envio para revisão

## Decisões em aberto

| ID | Decisão | Opções | Prazo |
|----|---------|--------|-------|
| 🔶 D1 | Gerenciamento de estado | `setState`/`ValueNotifier`, Provider, Riverpod, Bloc | antes do MVP |
| 🔶 D2 | Banco local | Drift (SQLite), `sqflite`, Hive CE, outro | antes do MVP |
| 🔶 D3 | Mês e fatura | mês-calendário ou ciclo com dia de fechamento por cartão | antes da modelagem |
| 🔶 D4 | Compras parceladas | fora do MVP, ou parcelas lançadas automaticamente nos meses seguintes | antes da modelagem |
| 🔶 D5 | Virada de mês | automática ou confirmada pelo usuário | Fase 3 |
| 🔶 D6 | Mudanças no mês-base | valem só para meses futuros ou também para o atual | Fase 3 (afeta a modelagem) |
| 🔶 D7 | Modelo de venda | app pago na loja, ou download grátis com desbloqueio único (exige as bibliotecas de compra das lojas) | antes da Fase 5 |
| 🔶 D8 | Formato de backup e exportação | JSON, CSV, XLSX; com ou sem criptografia | Fase 4 |
| 🔶 D9 | Identificadores do app | hoje: Android `br.com.carteiraeducada.carteira_educada`, iOS `br.com.carteiraeducada.carteiraEducada`. Não podem mudar depois de publicar | antes do primeiro envio |
