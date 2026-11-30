# Roadmap — Carteira Educada

App Flutter 100% offline (iOS e Android), pago, por cerca de R$ 19,90. Pagamento direto, sem teste grátis e sem compras no app. Organização financeira mensal a partir de um **mês base**, em cinco abas: Início, Receitas, Despesas, Investimentos e Configurações.

Estratégia de produto e arquitetura: [`docs/ESTRATEGIA.md`](docs/ESTRATEGIA.md).

Legenda: `[ ]` a fazer · `[x]` feito · 🔶 **decisão em aberto** · 🟦 **proposta** (recomendada em `docs/ESTRATEGIA.md`, aguarda o OK do Neto) · ✅ decidida

## Fase 0 — Setup (0.1.0)

- [x] Projeto Flutter para iOS e Android, git local e documentação inicial

## Fase 1 — Estratégia, decisões e modelagem

- [x] Estratégia de produto e arquitetura (`docs/ESTRATEGIA.md`)
- [x] Decisões definitivas do Neto: fatura, dias, sobra e déficit, anuais, investimento e venda
- [x] Incorporar à estratégia os aprendizados da planilha "Carteira Educada 2026"
- [x] Atualizar a "Visão do projeto" do `AGENTS.md` para as cinco abas
- [x] Identificador provisório igual no Android e no iOS (`com.example.carteiraeducada`)
- [ ] Neto responder às perguntas da seção 13 da estratégia (D12 a D15) e aprovar (ou trocar) D1, D2, D4, D5, D6 e D8

## Fase 2 — Fundação (domínio e banco)

- [ ] `Money` (centavos) e `MonthKey` (`yyyymm`), com formatação em R$ e pt-BR
- [ ] Regras em Dart puro, com testes: geração do mês, estados dos lançamentos, propagação de edições do mês base, resumo do mês (sem duplicar o que é pago no cartão), fechamento do mês e saldo de investimento
- [ ] Banco local (D2) com o esquema v1, repositórios, geração idempotente do mês e teste de migração
- [ ] Gerenciamento de estado (D1) e shell com as 5 abas e o seletor de mês

## Fase 3 — MVP das cinco abas

- [ ] **Onboarding:** receitas fixas, cartões, despesas fixas, anuais e valor investido inicial
- [ ] **Configurações:** mês base com vigência ("aplicar a partir de"), cartões (1 a 5 ativos, apelido, final, dia de pagamento e meta), "paga no cartão X", itens anuais (inteiros no mês) e valor investido inicial
- [ ] **Receitas:** confirmar, ajustar, alterar o previsto, "não ocorreu", receita avulsa e saque do investimento
- [ ] **Despesas:** contas com o mesmo fluxo, cada uma com seu dia; faturas com meta, real, saldo, data de pagamento e "+ Somar compra"; depósito no investimento; seção "Não previstos"
- [ ] **Investimentos:** saldo, previsão do mês, extrato e "Adicionar rendimento"
- [ ] **Início:** resumo do mês, barras fatura vs. meta, pendências e navegação entre passado e projeção
- [ ] **Fechar mês:** verificações, ajuste sugerido (receita ou despesa extra), sobra e déficit no investimento
- [ ] Abertura no mês atual e geração dos meses sem uso

Pronto quando o usuário configura o mês base, confirma e fecha o mês, vê o investimento atualizado e acompanha as metas em modo avião, sem perder dados ao fechar o app.

## Fase 4 — Segurança dos dados

- [ ] **Backup** em JSON pela folha de compartilhamento do sistema e **restauração** com backup automático antes
- [ ] Lembrete de backup (mais de 30 dias)
- [ ] Testar a migração de dados entre versões do app

## Fase 5 — Publicação nas lojas

Todo envio depende de aprovação do Neto.

- [ ] Nome, ícone, splash e identidade visual
- [ ] Registrar o domínio (se for o caso) e trocar o identificador provisório pelo definitivo (D9), antes de criar o app nas lojas
- [ ] Contas de desenvolvedor (Google Play e Apple), contratos de apps pagos, dados fiscais e bancários e inscrição nos programas de comissão reduzida
- [ ] Assinatura: keystore Android e time Apple (o projeto está sem `DEVELOPMENT_TEAM`)
- [ ] Política de privacidade e formulários de dados das lojas ("nenhum dado coletado")
- [ ] Capturas de tela, textos da ficha e preço
- [ ] Testes fechados (TestFlight e faixa de teste do Play) e envio para revisão

## Fase 6 — Pós-MVP

- [ ] Compromissos parcelados por cartão (v1.1)
- [ ] Notificações locais (dias de pagamento, itens a confirmar, mês a fechar)
- [ ] Exportação CSV e relatório anual
- [ ] Reserva de emergência como subdivisão do investimento (depende da D12)
- [ ] Projeções de patrimônio de 1 a 30 anos, com taxa anual
- [ ] Bloqueio com biometria ou PIN
- [ ] Categorias e compras detalhadas na fatura
- [ ] Widget na tela inicial

## Decisões

### Definitivas (Neto, 2026-11-30)

| ID | Decisão |
|----|---------|
| D3 ✅ | A fatura é um pagamento como qualquer outro: paga 1 vez no mês, na data que o usuário escolhe, e **conta no mês em que é paga**. **Cada cartão e cada despesa tem seu próprio dia** |
| D5a ✅ | Existe **fechamento do mês**. Se algo não bate, o app não deixa fechar e **sugere uma receita ou despesa extra de ajuste** |
| D7 ✅ | App **pago direto** (~R$ 19,90), **sem teste grátis e sem compras no app** |
| D10 ✅ | Toda **sobra** vai para o investimento e todo **déficit** sai dele |
| D11 ✅ | Itens anuais entram **inteiros** no mês deles |
| D16 ✅ | O **valor investido inicial** fica nas Configurações. A aba Investimentos só muda por receitas e despesas (sobra/déficit, depósitos/saques) e pelo botão **"Adicionar rendimento"** na própria aba |

### Pendentes

| ID | Decisão | Status | Proposta / opções | Prazo |
|----|---------|--------|-------------------|-------|
| D1 | Gerenciamento de estado | 🟦 proposta | **Riverpod** (`flutter_riverpod`, sem codegen no início). Alternativas: `ValueNotifier`, Provider, Bloc | antes da Fase 2 |
| D2 | Banco local | 🟦 proposta | **Drift (SQLite)**, por ser relacional, com transações, consultas reativas e migrações testáveis. Alternativas: `sqflite`, Hive CE | antes da Fase 2 |
| D4 | Compras parceladas | 🟦 proposta | **Fora do MVP**: o usuário informa o total da fatura. Na v1.1, "compromissos parcelados" só para mostrar quanto da meta já está comprometido | antes da modelagem |
| D5 | Virada de mês | 🟦 proposta | O app abre no mês atual, gera os meses sem uso e avisa sobre meses não fechados. Fechamento manual e em ordem | Fase 3 |
| D6 | Mudanças no mês base | 🟦 proposta | Valem **a partir do mês escolhido** (padrão: o atual), com vigência. Meses fechados nunca mudam. Nos meses já gerados, só mudam os itens ainda previstos e não alterados | antes da modelagem |
| D8 | Formato de backup e exportação | 🟦 proposta | **JSON completo**, sem criptografia, pela folha de compartilhamento. CSV no pós-MVP | Fase 4 |
| D9 | Identificador do app (bundle ID) | 🔶 pendente | Provisório nas duas plataformas: `com.example.carteiraeducada` (o Google Play não aceita `com.example`). Ainda não há domínio. O definitivo não muda depois de publicado | antes de criar o app nas lojas |
| D12 | Reserva de emergência | 🟦 **confirmar com o Neto** | **Unificar** com o patrimônio num saldo de investimentos; reserva como subdivisão pós-MVP | antes da modelagem |
| D13 | O que o fechamento confere | 🟦 proposta | Itens resolvidos, saldo esperado igual ao real e saldo não negativo. Em aberto: perda no investimento como despesa de ajuste | antes da modelagem |
| D14 | Fatura com real parcial | 🟦 proposta | Usar o real assim que informado (como na planilha). Alternativa: o maior entre real e meta até pagar | antes da modelagem |
| D15 | Reabrir mês fechado | 🟦 proposta | Só o último mês fechado | antes da modelagem |
