# Decisões — Carteira Educada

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
| D32 ✅ | **Arquitetura de edição e conversa com IA via JSON** (2026-12-15). Foco em IAs externas (ChatGPT, Gemini, Claude etc.) usando o JSON v3 enriquecido (`instrucoesParaIA` com as 5 abas, fórmulas e playbooks de fatura de cartão, extrato bancário e montagem do zero). Regra estrita: tudo que vem na fatura do cartão (inclusive assinaturas recorrentes) fica 100% em `cartoes` + `faturasDosMeses`; `despesasFixas` e `despesasDosMeses` são apenas contas do caixa/extrato. Inclui fluxo **Conversar com minha IA** (4 objetivos de prompt + envio direto para apps instalados no Android via `FileProvider` e **Copiar tudo (Prompt + JSON)**), **Colar JSON da IA**, extração tolerante de blocos ```` ```json ````, tela de conferência com diff (`backup_diff.dart`) e renomeação, além de abertura direta de `.json` no Android e iOS |
| D33 ✅ | **Virada AI-First via MCP + Firestore Read-Only** (2026-12-17). Toda entrada/edição de dados financeiros passa a ocorrer na conversa com a IA externa (ChatGPT, Claude, Gemini) conectada a um servidor **MCP remoto** (`mcp-server/`, Cloud Functions v2 / Cloud Run com OAuth 2.1 ligado ao Firebase Auth). O Cloud Firestore passa a ser a fonte única de dados (substituindo o Drift da D2 e o fluxo manual de arquivo JSON da D8/D20 a partir da v2), e o aplicativo Flutter atua como painel visual **100% somente leitura** em tempo real (`snapshots()`), com múltiplas interfaces e visualizações (`docs/ARQUITETURA_MCP.md`) |
| D34 ✅ | **Open Finance orientado ao usuário, sem agregador próprio** (2026-12-17). O Carteira Educada não acessa bancos diretamente nem contrata agregador de Open Finance. O MCP orienta o usuário a conectar suas contas via **Belvo** por conta própria (se quiser e já usar na IA) ou, caso não tenha Open Finance, a enviar extratos bancários e faturas de cartão dos últimos meses na conversa com a IA |
| D35 ✅ | **Histórico auditável da IA com Desfazer (Undo) ordenado em cascata e UI personalizável** (2026-12-17). Toda mutação feita pelo MCP grava um evento transacional em `mutations/` com `entityKey`, `dependsOnEntities` e snapshots `before`/`after`. No app, o usuário visualiza cada ação da IA e pode desfazer de forma ordenada (com cascata automática de dependentes, ex.: desfazer criação de cartão desfaz faturas/lançamentos vinculados) via Cloud Function `undoMutation`. O único documento gravável diretamente pelo cliente no Firestore é `users/{uid}/preferences/ui` (troca de UI, paletas de cores, tema e densidade) |
| D36 ✅ | **Esperado × realizado e valor investido informado** (Neto, 2026-12-21). **Mês base** sem itens anuais. **Mês atual** mostra realizado e esperado (o esperado vem do Mês base e aparece mesmo sem ter acontecido), com os cartões somados numa só despesa, também no Mês base (Neto, 2026-12-22; cada cartão conta pela meta, ou pelo gasto atual se passar dela; a meta de cada um fica no Início), e o Saldo atual no fim. **Início** termina com a previsão do mês, que diz se haverá depósito ou saque dos investimentos: despesas fixas e cartões aparecem somados numa linha, e cada cartão conta pelo maior entre a meta e o gasto, mesmo com a fatura paga (substitui a D14 na previsão). **Investimentos:** acaba o valor inicial; vale sempre o último valor informado, total e por banco, um por mês no histórico, e a projeção fica separada. Substitui a D23, a D27 e a regra "Mês atual 100% realizado". Contas antigas: o valor inicial gravado é lido como o valor informado no mês dele, sem migração |
| D37 ✅ | **Criptografia por usuário** (Neto, 2026-12-22). Cada conta tem uma chave própria, trancada pelo Cloud KMS, e o conteúdo financeiro é gravado criptografado; o servidor e o app da própria pessoa conseguem abrir. **Não é de ponta a ponta** e isso não pode ser prometido ao usuário. App + MCP mantidos. Ativação por etapas, cada uma com o ok do Neto (`docs/CRIPTOGRAFIA.md`) |
| D38 ✅ | **App gratuito e cobrança só do MCP** (Neto, 2026-12-22). O app é 100% gratuito e nunca é bloqueado; substitui o modelo de app pago (R$ 19,90). Cada gravação de dados financeiros pela IA abre um período de 30 dias; os dois primeiros são grátis e meses parados não contam. Do terceiro em diante, gravar exige um plano: **R$ 9,90 por 30 dias ou R$ 99 por ano**, avulso, sem renovação automática, pago no site. Sem plano, continuam livres o app, a leitura pela IA, o Desfazer e a exclusão da conta. A IA avisa sem mostrar preço nem link de pagamento (regra do ChatGPT), e o app não menciona a compra. Primeira etapa: só a contagem, com `USAGE_METERING=true`, depois de publicar a política de privacidade |
| D39 ✅ | **Despesas avulsas como uma despesa só, com detalhamento** (Neto, 2026-12-23). Toda despesa do caixa que não é fixa nem anual do Mês base é avulsa, e o servidor MCP garante isso ao gravar. O Mês atual soma todas numa linha única, que abre o detalhamento; fixas, anuais e cartões também abrem. O detalhamento mostra quantos pagamentos foram feitos e o dia de cada um (`paidOn`, opcional, nunca presumido). Compra no cartão continua só na fatura. Ajusta a D28: o dia passa a ser guardado e exibido no detalhamento, mas segue fora de cálculo e alerta |

### Pendentes

| ID | Decisão | Status | Proposta / opções | Prazo |
|----|---------|--------|-------------------|-------|
| D9 ✅ | Identificador do app (bundle ID) | `app.web.carteiraeducada` (Neto, 2026-12-11) | Vem do domínio `carteiraeducada.web.app` do Firebase, sem domínio próprio. Igual no Android e no iOS. Não muda depois de publicado | feito |
