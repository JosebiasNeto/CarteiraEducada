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
- [x] Neto responder às perguntas D12 a D15 e decidir D1 (signals) e D2 (Drift)
- [ ] Neto aprovar (ou trocar) D4, D5, D6 e D8 e definir D9

## Fase 2 — Fundação (domínio e banco) · 0.2.0

- [x] Dinheiro em centavos e `MonthKey` (`yyyymm`), com formatação em R$ e pt-BR
- [x] Regras em Dart puro, com testes: geração do mês, estados dos lançamentos, reconciliação de edições do mês base (só lançamentos intocados), resumo do mês (sem duplicar o que é pago no cartão), fechamento com travas lógicas e ajuste sugerido, reabertura em cascata e saldo do investimento
- [x] Banco Drift com o esquema v1, repositório, geração idempotente do mês e projeção editável (a primeira edição grava o mês)
- [x] Estado com signals (`BaseStore`, `InvestmentStore`, `MonthStore`) e GetIt, como no dpa
- [x] Shell com as 5 abas e o seletor de mês (Início abre no mês atual)
- [ ] Versões do mês base por vigência e "aplicar a partir de" um mês escolhido (D6). Hoje vale a partir do mês atual, sem histórico de versões
- [ ] Teste de migração do esquema (a partir da primeira versão publicada)

## Fase 3 — MVP das cinco abas

- [ ] **Onboarding:** receitas fixas, cartões, despesas fixas, anuais e valor investido inicial
- [x] **Configurações (versão simples):** receitas e despesas fixas, cartões (até 5 ativos, apelido, final, dia de pagamento e meta), "paga no cartão X", itens anuais (inteiros no mês), valor investido inicial e primeiro mês
- [ ] **Configurações:** "aplicar a partir de" (D6), reordenar itens, cor do cartão, troca da forma de pagamento ao encerrar um cartão e tela Sobre
- [x] **Receitas:** confirmar, ajustar, alterar o previsto, "não ocorreu", desfazer, receita avulsa e saque do investimento
- [x] **Despesas:** contas com o mesmo fluxo, cada uma com seu dia; faturas com meta, real, saldo, dia de pagamento e "+ Somar compra"; detalhe "pago no cartão"; depósito no investimento; seção "Não previstas"
- [ ] **Receitas e Despesas:** deslizar para confirmar, escolher a data completa e pagamento que passa para outro mês
- [x] **Investimentos:** saldo, previsão do mês, extrato e "Adicionar rendimento"
- [ ] **Investimentos:** excluir rendimento pela interface
- [x] **Início:** resumo do mês, barras fatura vs. meta, investimento, contagem de pendências e navegação entre meses passados e futuros (todos editáveis)
- [ ] **Início:** lista de pendências com data passada, aviso de meses anteriores não fechados e deslize lateral entre meses
- [x] **Fechar mês:** travas lógicas, conferência do saldo real, ajuste sugerido (receita ou despesa extra; perda como despesa), sobra e déficit no investimento, reabrir qualquer mês
- [x] Abertura no mês atual e geração dos meses sem uso desde o primeiro mês
- [ ] Widget tests dos fluxos de fatura, fechamento e Configurações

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
- [ ] Projeções de patrimônio de 1 a 30 anos, com taxa anual
- [ ] Bloqueio com biometria ou PIN
- [ ] Categorias e compras detalhadas na fatura
- [ ] Widget na tela inicial

## Decisões

### Definitivas (Neto, 2026-11-30)

| ID | Decisão |
|----|---------|
| D1 ✅ | Gerenciamento de estado com **signals** (`package:signals`, stores com `Signal`/`computed`/`effect`, widgets com `Watch`) e **GetIt** para injeção de dependência, **igual ao dpa**. Substitui a proposta de Riverpod |
| D2 ✅ | Banco local **Drift (SQLite)** |
| D3 ✅ | A fatura é um pagamento como qualquer outro: paga 1 vez no mês, na data que o usuário escolhe, e **conta no mês em que é paga**. **Cada cartão e cada despesa tem seu próprio dia** |
| D5a ✅ | Existe **fechamento do mês**. Se algo não bate, o app não deixa fechar e **sugere uma receita ou despesa extra de ajuste** |
| D7 ✅ | App **pago direto** (~R$ 19,90), **sem teste grátis e sem compras no app** |
| D10 ✅ | Toda **sobra** vai para o investimento e todo **déficit** sai dele |
| D11 ✅ | Itens anuais entram **inteiros** no mês deles |
| D12 ✅ | Um **saldo único chamado "Investimento"**. **Não existe reserva de emergência** (nem como subdivisão) |
| D13 ✅ | O fechamento só tem **travas lógicas**: mês não futuro e não anterior ao primeiro mês, mês anterior fechado, saldo real igual ao esperado e saldo não negativo. Se o saldo não bate, sugere ajuste. **Perda no investimento entra como despesa extra**. Pendências são só aviso |
| D14 ✅ | **Fatura abaixo da meta vale o valor real**, e a diferença vira **sobra** para investir |
| D15 ✅ | **Todo mês pode ser editado**, inclusive passados, futuros e fechados. A pessoa pode programar receitas e despesas futuras; um mês futuro editado passa a ser gravado. Editar um mês fechado o reabre (e os fechados depois dele). Fora as travas lógicas, o app é o mais livre possível. Saem as regras de "reabrir só o último mês" e de meses futuros como projeção não editável |
| D16 ✅ | O **valor investido inicial** fica nas Configurações. A aba Investimentos só muda por receitas e despesas (sobra/déficit, depósitos/saques) e pelo botão **"Adicionar rendimento"** na própria aba |

### Pendentes

| ID | Decisão | Status | Proposta / opções | Prazo |
|----|---------|--------|-------------------|-------|
| D4 | Compras parceladas | 🟦 proposta | **Fora do MVP**: o usuário informa o total da fatura. Na v1.1, "compromissos parcelados" só para mostrar quanto da meta já está comprometido | antes da v1.1 |
| D5 | Virada de mês | 🟦 proposta | O app abre no mês atual, gera os meses sem uso e avisa sobre meses não fechados. Fechamento manual e em ordem (já implementado assim na 0.2.0) | Fase 3 |
| D6 | Mudanças no mês base | 🟦 proposta | Valem **a partir do mês escolhido** (padrão: o atual), com vigência. Meses fechados nunca mudam. Nos meses já gerados, só mudam os itens ainda previstos e não alterados. Na 0.2.0, vale sempre a partir do mês atual | Fase 3 |
| D8 | Formato de backup e exportação | 🟦 proposta | **JSON completo**, sem criptografia, pela folha de compartilhamento. CSV no pós-MVP | Fase 4 |
| D9 | Identificador do app (bundle ID) | 🔶 pendente | Provisório nas duas plataformas: `com.example.carteiraeducada` (o Google Play não aceita `com.example`). Ainda não há domínio. O definitivo não muda depois de publicado | antes de criar o app nas lojas |
