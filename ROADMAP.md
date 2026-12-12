# Roadmap — Carteira Educada

> **Ritmo:** ativo

App Flutter offline (iOS e Android; a internet só é usada no botão "Atualizar Selic" e nas atualizações OTA do Shorebird), pago, por cerca de R$ 19,90. Pagamento direto, sem teste grátis e sem compras no app. Organização financeira mensal a partir de um **mês base**, em cinco abas: Início, Mês, Mês base, Investimentos e Configurações.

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
- [x] Decidir D4 (sem parcelas no MVP), D5 (virada de mês), D6 ("aplicar a partir de") e D8 (backup JSON)
- [x] Neto definir D9: `app.web.carteiraeducada` (2026-12-11)

## Fase 2 — Fundação (domínio e banco) · 0.2.0 / 0.3.0

- [x] Dinheiro em centavos e `MonthKey` (`yyyymm`), com formatação em R$ e pt-BR
- [x] Regras em Dart puro, com testes: geração do mês, estados dos lançamentos, reconciliação de edições do mês base (só lançamentos intocados), resumo do mês (sem duplicar o que é pago no cartão), fechamento com travas lógicas e ajuste sugerido, reabertura em cascata e saldo do investimento
- [x] Banco Drift com o esquema v1, repositório, geração idempotente do mês e projeção editável (a primeira edição grava o mês)
- [x] Estado com signals (`BaseStore`, `InvestmentStore`, `MonthStore`) e GetIt, como no dpa
- [x] Shell com as 5 abas e o seletor de mês (Início abre no mês atual)
- [x] Versões do mês base por vigência e "aplicar a partir de" um mês escolhido (D6), sem alterar meses anteriores (esquema v2)
- [x] Teste de migração do esquema (v1 → v2)

## Fase 3 — MVP das cinco abas · 0.2.0 / 0.3.0

- [x] **Onboarding:** pede só o valor investido inicial e entra no app (0.4.0)
- [x] **Configurações:** receitas e despesas fixas, cartões (sem limite de quantidade, apelido, final, dia de pagamento e meta), "paga no cartão X", itens anuais (inteiros no mês), "aplicar a partir de" (D6), valor investido inicial, primeiro mês e backup JSON
- [ ] **Configurações (acabamento):** reordenar itens, cor do cartão, troca da forma de pagamento ao encerrar um cartão e ~~tela Sobre~~ (feita na 0.9.0)
- [x] **Campo de valor único** com máscara de moeda e teclado numérico (0.4.0)
- [x] **Receitas:** confirmar, ajustar, alterar o previsto, "não ocorreu", desfazer, receita avulsa e saque do investimento
- [x] **Despesas:** contas com o mesmo fluxo, cada uma com seu dia; faturas com meta, real, saldo, dia de pagamento e "+ Somar compra"; detalhe "pago no cartão"; depósito no investimento; seção "Não previstas"
- [x] **Receitas e Despesas:** deslizar para confirmar e pagamento que passa para outro mês (mover para o mês seguinte / voltar para a origem)
- [x] **Investimentos:** saldo, previsão do mês, extrato, "Adicionar rendimento" e excluir rendimento pela interface
- [x] **Início:** metas dos cartões no topo (barra geral e uma por cartão, 0.4.0), resumo do mês, investimento, lista de pendências do mês (com destaque para data passada), aviso de meses anteriores não fechados (D5), navegação e deslize lateral entre meses (todos editáveis)
- [x] **Fechar mês:** travas lógicas, conferência do saldo real, ajuste sugerido (receita ou despesa extra; perda como despesa), sobra e déficit no investimento, reabrir qualquer mês
- [x] Abertura no mês atual e geração dos meses sem uso desde o primeiro mês
- [x] Widget tests dos fluxos principais (onboarding, abas, pendências, deslizar para confirmar, mover pagamento, D6 em Configurações, fatura, fechamento, exclusão de rendimento e backup JSON)

Pronto quando o usuário configura o mês base, confirma e fecha o mês, vê o investimento atualizado e acompanha as metas em modo avião, sem perder dados ao fechar o app.

## Fase 4 — Segurança dos dados · 0.3.0

- [x] **Backup** em JSON pela folha de compartilhamento do sistema e **restauração** a partir de arquivo, com validação, resumo, confirmação e backup automático local antes de sobrescrever (D8)
- [x] **Arquivo único de backup e conversa com IA** (formato v2), com prévia antes de importar (D20, 0.5.0)
- [x] **Relatórios** isolados: importar cria um novo, escolher o ativo, renomear e excluir (D21, 0.6.0)
- [x] Lembrete de backup (mais de 30 dias) no Início
- [x] Testar a migração de dados entre versões do esquema (v1 → v2 → v3; repetir a cada nova versão publicada)

## Fase 4.5 — Reorganização · 0.7.0

Plano: [`docs/REORGANIZACAO_0_7.md`](docs/REORGANIZACAO_0_7.md). Substitui as telas e o fechamento do mês descritos nas fases 2 e 3.

- [x] Abas Início, Mês, Mês base, Investimentos e Configurações
- [x] Valor investido calculado pelo que foi executado, sem fechamento do mês
- [x] Rendimentos, prejuízos e projeção com a Selic
- [x] Formato v3 do arquivo, com importação de v1 e v2
- [x] Migração do banco (v3 → v4) testada com um banco da 0.6.1
- [x] Excluir os arquivos sem uso, com o OK do Neto: `lib/domain/rules/month_closing.dart` e `lib/features/home/widgets/close_month_sheet.dart`

### Ajustes · 0.7.1

- [x] Cartões separados das despesas fixas nas telas, nos cálculos, no banco (v4 → v5) e no arquivo v3
- [x] Aba "Mês" renomeada para "Mês atual"
- [x] Seções com total no cabeçalho, que recolhem e expandem, em Mês atual e Mês base

### Ajustes · 0.7.2

- [x] Início com despesas e receitas só com o valor, e as faturas editáveis só ali
- [x] Mês atual sem nenhuma referência a cartões
- [x] Excluir o arquivo sem uso `lib/features/cards/screens/cards_screen.dart` (OK do Neto)

### Ajustes · 0.8.0

- [x] Renda passiva em valores de hoje, safe area nas folhas, itens fixos a partir de meses anteriores (só valem se confirmados)
- [x] `fastlane/Fastfile`, `shorebird.yaml`, `docs/FASTLANE.md` e `tools/instagram/publicar_reel.py` (substitui o `codemagic.yaml`, removido)
- [ ] Neto: configurar credenciais locais (`fastlane/.env`, `android/key.properties`, Play Console e App Store Connect, `docs/FASTLANE.md`)
- [ ] Neto: perfil profissional, página, app da Meta e token do Instagram (`docs/INSTAGRAM.md`)
- [ ] Inflação editável (hoje fixa em 4,5% ao ano; guardar no arquivo exige subir o formato)

### Ajustes · 0.7.4

- [x] Sem dia nem data em nenhum item, sem o alerta de "data passada" e sem `month_pendencies.dart`
- [x] Arquivo v3 sem `dia` e `diaPagamento` (arquivos antigos ainda entram, ignorando esses campos)
- [ ] Migração de limpeza do banco: apagar as colunas `day` e `paymentDay`, hoje sem uso (exige teste com dados reais antes)

### Ajustes · 0.7.3

- [x] Mês atual com os totais "Receitas totais" e "Despesas gerais"
- [x] Meta de investimento mensal = "Sobra para investir" do Mês base, sem campo editável
- [x] Investimentos só com valor investido, rendimento, prejuízo e projeção

## Fase 5 — Publicação nas lojas

Todo envio depende de aprovação do Neto.

- [ ] A 0.9.0 mexe em código nativo (ícones, permissões, Gradle): não vai por patch OTA, só em release de loja

- [ ] Nome, ícone, splash e identidade visual
- [x] Identificador definitivo `app.web.carteiraeducada` aplicado no Android, no iOS e no Fastlane (D9); sem domínio próprio, só o do Firebase
- [ ] Contas de desenvolvedor (Google Play e Apple), contratos de apps pagos, dados fiscais e bancários e inscrição nos programas de comissão reduzida
- [ ] Assinatura: keystore Android (o time Apple já está no projeto)
- [x] Tela Sobre com política de privacidade no app e `site/privacidade.html` pronta (0.9.0)
- [x] Projeto Firebase `carteiraeducada` criado e `site/` publicada em https://carteiraeducada.web.app (política em `/privacidade.html`, 2026-12-11)
- [ ] Preencher os formulários de dados das lojas ("nenhum dado coletado")
- [x] Textos da ficha (pt-BR) em `fastlane/metadata`, aguardando revisão do Neto; o preço (R$ 19,90) é definido no Play Console e na App Store Connect
- [ ] Capturas de tela
- [ ] Testes fechados (TestFlight e faixa de teste do Play) e envio para revisão

## Fase 6 — Pós-MVP

- [ ] Compromissos parcelados por cartão (v1.1, D4)
- [ ] Notificações locais (dias de pagamento, itens a executar)
- [ ] Exportação CSV e relatório anual
- [x] Projeções de patrimônio de 1 a 30 anos, com taxa anual (0.7.0)
- [x] Bloqueio com biometria ou PIN
- [ ] Categorias e compras detalhadas na fatura
- [ ] Widget na tela inicial

## Decisões

### Definitivas (Neto, 2026-11-30)

| ID | Decisão |
|----|---------|
| D1 ✅ | Gerenciamento de estado com **signals** (`package:signals`, stores com `Signal`/`computed`/`effect`, widgets com `Watch`) e **GetIt** para injeção de dependência, **igual ao dpa**. Substitui a proposta de Riverpod |
| D2 ✅ | Banco local **Drift (SQLite)** |
| D3 ✅ | A fatura é um pagamento como qualquer outro: paga 1 vez no mês e **conta no mês em que é paga**. ~~Cada cartão e cada despesa tem seu próprio dia~~ (removido na 0.7.4, D28) |
| D4 ✅ | **Compras parceladas fora do MVP:** o usuário informa o total da fatura (que já inclui as parcelas do mês). Na v1.1, "compromissos parcelados" por cartão apenas para mostrar quanto da meta já está comprometido |
| D5 ✅ | **Virada de mês:** o app abre sempre no mês atual, gera os meses sem uso desde o primeiro mês e avisa no Início sobre meses anteriores não fechados. Fechamento é sempre manual e em ordem |
| D5a ✅ | Existe **fechamento do mês**. Se algo não bate, o app não deixa fechar e **sugere uma receita ou despesa extra de ajuste** |
| D6 ✅ | **Mudanças no mês base:** perguntam **"Aplicar a partir de:"** (padrão: mês atual, ou primeiro mês aberto se o atual já estiver fechado), com vigência por versão. Meses anteriores e meses fechados nunca mudam; meses abertos já gerados a partir do mês escolhido atualizam apenas lançamentos intocados |
| D7 ✅ | App **pago direto** (~R$ 19,90), **sem teste grátis e sem compras no app** |
| D8 ✅ | **Backup e exportação em JSON completo**, sem criptografia, pela folha de compartilhamento do sistema; importação a partir de arquivo com validação, resumo e confirmação (desde a D21, sempre num relatório novo); lembrete após 30 dias. CSV fica no pós-MVP |
| D10 ✅ | Toda **sobra** vai para o investimento e todo **déficit** sai dele |
| D11 ✅ | Itens anuais entram **inteiros** no mês deles |
| D12 ✅ | Um **saldo único chamado "Investimento"**. **Não existe reserva de emergência** (nem como subdivisão) |
| D13 ✅ | O fechamento só tem **travas lógicas**: mês não futuro e não anterior ao primeiro mês, mês anterior fechado, saldo real igual ao esperado e saldo não negativo. Se o saldo não bate, sugere ajuste. **Perda no investimento entra como despesa extra**. Pendências são só aviso |
| D14 ✅ | **Fatura abaixo da meta vale o valor real**, e a diferença vira **sobra** para investir |
| D15 ✅ | **Todo mês pode ser editado**, inclusive passados, futuros e fechados. A pessoa pode programar receitas e despesas futuras; um mês futuro editado passa a ser gravado. Editar um mês fechado o reabre (e os fechados depois dele). Fora as travas lógicas, o app é o mais livre possível. Saem as regras de "reabrir só o último mês" e de meses futuros como projeção não editável |
| D16 ✅ | O **valor investido inicial** fica nas Configurações. A aba Investimentos só muda por receitas e despesas (sobra/déficit, depósitos/saques) e pelo botão **"Adicionar rendimento"** na própria aba |

### Definitivas (Neto, 2026-12-03, teste da 0.3.0 no iPhone)

| ID | Decisão |
|----|---------|
| D17 ✅ | **Modelo mental:** receitas fixas, despesas fixas e uma meta para cada cartão, acompanhando tudo no mês. O **Início** destaca as metas dos cartões. As 5 abas continuam |
| D18 ✅ | **Cartões ilimitados** |
| D19 ✅ | **Onboarding só com o valor investido inicial.** O primeiro mês é o atual, editável em Configurações |
| D20 ✅ | **Um arquivo só** para backup, restauração e conversa com a IA que a pessoa já tem. O app não acessa a internet: a pessoa compartilha o arquivo e importa o que a IA devolver, depois de conferir o resumo |
| D21 ✅ | **Relatórios:** cada um é uma estrutura completa e isolada do app, e eles nunca se mesclam. Os dados existentes são o **Relatório padrão**. Qualquer relatório pode ser excluído; excluir o único apaga todos os dados do app e deixa um padrão novo e vazio (0.6.1). **Importar sempre cria um relatório novo**, com o nome do arquivo. Exportar leva o relatório ativo. Ações: escolher o ativo, renomear e excluir (sem duplicar) |

### Definitivas (Neto, 2026-12-03, reorganização 0.7.0)

| ID | Decisão |
|----|---------|
| D22 ✅ | **Abas:** Início (leitura, exceto o valor das faturas), Mês (edição), Mês base, Investimentos e Configurações |
| D23 ✅ | **O valor investido nunca é editado direto.** Muda pelo valor inicial (com mês e ano), pelo resultado do que foi executado e por rendimentos ou prejuízos. Substitui o fechamento do mês (D5, D5a, D10 e D13) e a regra de perda como despesa |
| D24 ✅ | **Projeção** com a sobra do Mês base (calculada) e taxa editável. A Selic é buscada na internet só quando a pessoa toca no botão; fora isso, o app é offline |
| D25 ✅ | **Arquivo v3**, com meses anteriores e futuros. v1 e v2 continuam aceitos |

### Definitivas (Neto, 2026-12-03, ajustes 0.7.1)

| ID | Decisão |
|----|---------|
| D26 ✅ | **Cartão não é despesa fixa.** As faturas entram no resumo do mês como faturas, não como despesas |
| D27 ✅ | **Os cartões do mês só aparecem no Início** (0.7.2). O Mês atual tem só receitas e despesas, previstas e avulsas |
| D28 ✅ | **Sem dia nem data de pagamento** (0.7.4). Cada conta está amarrada ao mês; o dia em que a pessoa paga não entra em cálculo, ordem ou alerta. Saíram os campos de dia, o alerta "data passada" e o `month_pendencies.dart`. A descrição (nome) do item serve para anotar o vencimento, se a pessoa quiser. O arquivo v3 deixou de ter `dia` e `diaPagamento`, e os arquivos antigos continuam entrando. O banco manteve as colunas, sem uso |
| D29 ✅ | **CI/CD local no Mac com Fastlane + Shorebird** (2026-12-09). Substitui o Codemagic. Releases Android (`.aab` para faixa interna do Play) e iOS (`.ipa` para TestFlight) e patches OTA são gerados localmente no Mac via `fastlane` + `shorebird` (`fastlane/Fastfile`, `shorebird.yaml`, `docs/FASTLANE.md`) |
| D30 ✅ | **Governança técnica e alinhamento de toolchain** (2026-12-10). Regras importadas do `bylb`: `tool/check_boundaries.sh` (5 regras vivas), `analysis_options.yaml` rigoroso, `.github/workflows/ci.yml`, skills `.agents/skills/` (`signals-audit` e `cross-review`), encapsulamento das stores com `ReadonlySignal` + `_isDisposed`, e atualização para Flutter `3.50.2` / `material_ui` / `signals` v7 (`SignalBuilder`) / Gradle `9.5.0` + AGP `9.3.1` |
| D31 ✅ | **Bloqueio local estilo banco** (2026-12-11). PIN opcional de 6 dígitos com salt e SHA-256 iterado (10.000 rodadas) salvo exclusivamente no armazenamento seguro do aparelho (`FlutterSecureStorage`, fora do SQLite e do JSON de backup), desbloqueio opcional por biometria (`local_auth`), pausa temporária de 30s após 5 tentativas erradas, cortina opaca no seletor de apps e suspensão temporária do rebloqueio durante exportação/importação de backup |

### Pendentes

| ID | Decisão | Status | Proposta / opções | Prazo |
|----|---------|--------|-------------------|-------|
| D9 ✅ | Identificador do app (bundle ID) | `app.web.carteiraeducada` (Neto, 2026-12-11) | Vem do domínio `carteiraeducada.web.app` do Firebase, sem domínio próprio. Igual no Android e no iOS. Não muda depois de publicado | feito |
