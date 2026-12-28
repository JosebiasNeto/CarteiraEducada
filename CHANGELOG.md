# Changelog

Formato baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/), com [versionamento semântico](https://semver.org/lang/pt-BR/).

## [1.0.1] - Em preparação

### Segurança

- **Criptografia por usuário (D37) ativada em produção:** recuperação pontual (PITR) de 7 dias habilitada no Firestore, `DATA_ENCRYPTION_WRITE=true` ligado e publicado no servidor (simulação confirmou 0 usuários em claro para migrar), e `site/excluir-conta.html`, `site/privacidade.html` e `lib/features/about/privacy_texts.dart` atualizados para refletir a chave própria por conta protegida pelo Google Cloud KMS e a expiração em até 7 dias das cópias técnicas de recuperação. API do Secret Manager habilitada no projeto para a etapa de cobrança Stripe.
- **Servidor MCP:** biblioteca de validação atualizada (zod 4.6) e lista de bancos limitada a 100 por atualização de investimentos.
- **Criptografia por usuário (D37), servidor publicado com a gravação criptografada ainda desligada:** o servidor passa a saber gravar cada conta com uma chave própria (AES-256-GCM, trancada pelo Cloud KMS), e o app lê os dois formatos, em claro e criptografado. Inclui a função `getDataKey`, o script de migração com simulação e as regras de `userKeys`. Formato e ativação em `docs/CRIPTOGRAFIA.md`.
- **Saída e exclusão da conta** apagam do aparelho a cópia local dos dados e a chave, com nova tentativa se a limpeza falhar. A exclusão no servidor remove primeiro as conexões de IA.
- **Autorização da IA:** o servidor recusa pedidos de aplicativos não registrados ou com endereço de retorno diferente do registrado, e a tela mostra o nome do aplicativo e o destino, avisa quando o destino não é conhecido e pede confirmação depois do login.

### Alterado

- **Receita recebida em partes** aparece como "Recebido X de Y": só o que entrou conta como realizado, e o resto continua esperado (D47).
- **Início com analisadores (D45):** sai o seletor de mês e entram 14 cards, cada um com uma leitura curta e a sua página: pergunta do momento, quanto ainda posso gastar, quanto por dia, receitas, cartões, contas, avulsas, categorias, dinheiro a mais, para investir, comparação entre meses, gastos que se repetem, como o mês deve fechar e recados da IA. Todas as páginas têm o botão "Organizar com a IA". Dá para esconder, mudar a ordem e restaurar em Configurações.
- **Os 10 modos de visualização acabam.** Mês atual, Mês base e Investimentos ficam iguais para todos.
- **Mês atual sem meta de cartão (D46):** uma linha por banco, com o valor real da fatura, e o que estava previsto no Mês base separado do que não estava.

### Corrigido

- **Importação de extrato:** Pix de mesmo nome e valor em dias diferentes deixava de entrar, como se fosse repetido (D49).
- **Cartão, item fixo ou anual com data de fim** não é mais reaberto ao mudar o banco, o apelido ou outro campo (D50).
- **Fatura paga sem valor informado** vale zero no gasto do mês, e não mais a meta do cartão.
- **Conta fixa, anual ou cartão novo entra no mês na hora:** ao cadastrar ou alterar um item pela IA, o servidor recalculava o mês sem enxergar a mudança que ainda ia gravar, e o item só aparecia na alteração seguinte. A transação do Firestore agora considera as próprias gravações.
- **Senha errada** mostra "E-mail ou senha inválidos." também quando o Firebase responde `wrong-password`.

### Adicionado

- **Servidor MCP:**
  - **Regras de lançamento (D47):** `import_transactions` recebe todo o caixa e marca sozinho o item fixo correspondente, soma receita recebida em partes no mesmo item e grava o resto como avulsa ou receita fora do previsto. No dia a dia a IA não pede mais confirmação para gravar.
  - **Lista fechada de perguntas (D48):** as respostas trazem `questions`, e a nova tool `answer_question` grava o que a pessoa respondeu. Conta fixa paga de novo entra como avulsa até a pessoa dizer se é o mesmo pagamento, uma duplicidade ou um adiantamento. "É o mesmo pagamento" apaga a avulsa, e reimportar o extrato não a recria.
  - Nova tool `register_early_payment` para conta paga adiantado (D41).
  - Campos opcionais: dia de vencimento em item fixo (D42), banco do cartão (D43) e a que a receita se refere (D44).
  - `get_ui_preferences` e `update_ui_preferences` leem e gravam os analisadores do Início.
- **Boas-vindas sobre privacidade:** na primeira abertura, o app explica em três telas o que faz, onde ficam os dados, quem pode acessá-los e como excluir a conta, com link para a política. A tela Sobre usa os mesmos textos.
- **Política de privacidade reescrita para a LGPD** (`site/privacidade.html`): responsável, dados tratados e finalidade, proteção, compartilhamento, dados fora do Brasil, prazo e direitos. Diz com clareza que a proteção não é de ponta a ponta; a chave por pessoa só entra no texto depois de ativada.
- **Testes E2E locais:** 14 fluxos do app, do MCP e do site em emuladores, com Stripe simulada (`scripts/e2e-local.sh`, `docs/testes-e2e.md`).
- **Despesas avulsas numa linha só, com detalhamento (D39):**
  - **MCP:** toda despesa do caixa que não é fixa nem anual é gravada como avulsa, e `get_month_details` devolve o grupo somado em `oneOffExpenses`. Lançar de novo uma despesa fixa que já está no mês é recusado, com a orientação de usar `mark_entry_status`. Novo campo opcional `paidOn` (dia do pagamento) em `mark_entry_status`, `upsert_month_entry`, `update_card_invoice` e `batch_update_card_invoices`; `import_transactions` grava a data do extrato e ignora datas inexistentes ou futuras.
  - **Mês atual:** as avulsas aparecem somadas numa única linha, "Despesas avulsas". Ela, as fixas, as anuais e os cartões abrem o detalhamento: quantos pagamentos já foram feitos, total pago, dia, categoria e nota de cada um, por mês. Pagamento sem dia gravado mostra "Dia não informado".
  - **Início:** "Despesas não previstas" passa a se chamar "Despesas avulsas".
- **Planos e pagamento pela Stripe (D38), desligados por padrão:**
  - Pagamento avulso no Stripe Checkout (R$ 9,90 por 30 dias ou R$ 99 por ano); o servidor define o valor, confirma pelo webhook assinado, não soma o mesmo pagamento duas vezes e desconta os dias no reembolso total e na contestação (devolvidos se ela for ganha).
  - `assinar.html` mostra até quando o plano vale e só confirma o pagamento quando a validade aumenta.
  - Com `PLAN_ENFORCEMENT=true`, gravar pela IA a partir do 3º período exige plano, e a IA avisa ao abrir o último período grátis. Leitura, Desfazer e app seguem livres.
  - Novas páginas `planos.html`, `assinar.html` e `termos.html`; privacidade e exclusão de conta citam os pagamentos. Ativação em `docs/PAGAMENTOS.md`.
- **Contagem de uso do MCP (D38), ligada em produção em 2026-12-23:** com `USAGE_METERING=true`, a gravação de dados financeiros pela IA abre um período de 30 dias em `users/{uid}/billing/status`. Não bloqueia ninguém, não conta consultas nem o Desfazer e só o servidor acessa. A política de privacidade passa a citar o registro.
- **Esperado × realizado e valor investido informado (D36):**
  - **Mês base:** itens anuais saem da tela; continuam entrando no mês em que ocorrem. As metas dos cartões aparecem somadas, como uma só despesa.
  - **Mês atual:** cards de Receitas e Despesas com realizado e esperado. O que falta receber ou pagar aparece sem check, os cartões aparecem somados numa só despesa (cada um pela meta, ou pelo gasto atual se passar dela), e a tela termina com o **Saldo atual**. Corrige a despesa fixa pendente que não aparecia.
  - **Início:** o Resumo do mês passa a ser sempre o último card e mostra a previsão (com os imprevistos), indicando **depósito** ou **saque** dos investimentos. Despesas fixas e cartões vêm somados numa linha, e cada cartão conta pelo maior entre a meta e o gasto, mesmo com a fatura paga.
  - **Investimentos:** mostra o último valor informado, total e por banco, com histórico por mês e projeção separada. Corrige o valor que aparecia maior que o informado, porque o app somava a ele o resultado do mês. Saem o valor inicial e os rendimentos/prejuízos; contas antigas usam o valor inicial já gravado, sem migração.
  - `mcp-server/`: nova tool `update_investment_balance` no lugar de `set_initial_investment` e `add_investment_move`; `get_month_details` e `get_financial_overview` devolvem esperado, realizado, saldo atual e previsão; instruções da IA atualizadas. `firestore.rules`: leitura de `investmentSnapshots`.
- **Vários conectores gratuitos de Open Finance (Cumbuca, Belvo e UPX):** o guia do MCP (`get_data_import_guide`, resource `carteira://guia-importacao-dados`, prompt `importar_via_belvo`, playbook e instruções), a tela "Conectar IA (MCP)" e `site/conectar.html` passam a apresentar os três conectores com URL e link, explicam que cada um costuma liberar uma conta grátis e que quem tem mais de uma conta pode usar mais de um; `import_transactions` orienta `externalId` prefixado pelo conector.
- **Importação de dados facilitada (Belvo, extratos e faturas):**
  - `mcp-server/`: nova tool `import_transactions` (até 200 transações do caixa, `dryRun`, deduplicação determinística e Undo em cascata), tool `get_data_import_guide`, resource `carteira://guia-importacao-dados` e prompt `importar_via_belvo`, com passo a passo e links da Belvo e dicas de exportação por banco.
  - App Flutter: tela "Conectar IA (MCP)" ganha "Enviar seus dados" com Belvo (autorizar, copiar URL do conector, guiar conexão e importar via Claude/ChatGPT), envio de extratos/faturas e aviso de privacidade.
  - `site/conectar.html`: guia público com os mesmos passos e prompts prontos.

- **Melhorias no MCP e exibição de notas (a partir do fluxo real de uso):**
  - `mcp-server/`: adicionadas as tools atômicas `batch_update_card_invoices` (1–24 faturas em uma única transação) e `schedule_card_series` (parcelas/assinaturas mensais consecutivas com numeração automática `N/M` e `archiveAfterLastMonth` opcional), com Undo em cascata preservado.
  - `mcp-server/`: removida a tool `switch_or_create_report` (conta única sem fragmentação em múltiplos relatórios) e atualizado o playbook (`instructions`, `carteira://playbook-assistente`, prompts e `assistantGuidance`) cobrindo as 4 abas, o padrão de cartões virtuais como envelopes (`cardFocus` + `cardColors`), checagem obrigatória de itens anuais, notas curtas (`note`) e publicação de insights (`publish_insight`).
  - `mcp-server/`: `get_onboarding_status` passa a reportar `counts.insights` e cobrar itens anuais e publicação de insights em `missingSteps`.
  - App Flutter: `CardGoalsCard` e `EntryTile` agora exibem o campo `note` gravado pela IA (ex.: `"Fatura parcial..."`, `"App Coders 7/12"`, `"Pago R$ 1.000 em 05/12"`).

- **Separação clara entre Realizado × Meta, Investimento futuro estimado e refinamentos de UX:**
  - **Mês base:** seções **Despesas anuais** e **Receitas anuais** passam a aparecer sempre visíveis (com estado vazio orientativo quando não houver itens), e **Sobra para investir** volta a usar cor verde (com suporte a override de `variancePositiveHex`).
  - **Mês atual (100% realizado):** exibe apenas receitas e despesas efetivamente executadas (`done`); meses futuros ficam obrigatoriamente zerados mesmo que haja metas ou faturas previstas gravadas no Firestore.
  - **Início (comparativo Meta × Executado):** remove a badge de relatório da AppBar e as bolinhas de status nos cartões (`CardGoalsCard`), exibe o realizado junto das metas em **Despesas gerais** / **Receitas totais** e detalha meta vs. executado no **Resumo do mês**.
  - **Investimentos (estimativa futura + botão "Hoje"):** o atalho **Hoje** sai de dentro do seletor de mês (`MonthHeader`) e vai para a AppBar à direita (`TodayAppBarAction`, também em Início e Mês atual). Em meses futuros, exibe o **valor estimado** acumulando a sobra mensal do Mês base (respeitando vigência de cartões e itens), com badge **Meta futura** e detalhamento de saldo real + aporte estimado.
  - **Configurações:** removida a seção **Relatórios** (dados sincronizados diretamente do Firebase via MCP).

- **Preparação da release nativa `1.0.1+20` com lançamento prioritário nos apps de IA:**
  - `AiAppTarget` em `lib/domain/rules/ai_connect_links.dart` e envio de `androidPackage` / `iosAppUrls` pelo `MethodChannelAiLauncher` (`lib/data/platform/ai_launcher.dart`) a partir da `ConnectAiScreen`.
  - Android: `MainActivity.kt` tenta abrir o app instalado (intent direcionado ao pacote → launcher do pacote → navegador) e `AndroidManifest.xml` declara `<intent>` `ACTION_VIEW` para `https` em `<queries>`.
  - iOS: `AppDelegate.swift` tenta Universal Link direto no app → URL schemes (`claude://`, `chatgpt://`) → Safari, com `LSApplicationQueriesSchemes` em `ios/Runner/Info.plist`.
  - Versão atualizada para `1.0.1+20` (`pubspec.yaml` e `lib/core/app_info.dart`), notas da versão em `fastlane/metadata/pt-BR/release_notes.txt` e exclusão de `videos/**` em `analysis_options.yaml` para manter `dart analyze` verde na raiz.

- **Fase 0 — Arquitetura AI-First via MCP e Firestore Read-Only:**
  - Especificação técnica completa em `docs/ARQUITETURA_MCP.md` (modelo Firestore, servidor MCP remoto com OAuth 2.1, engine de mutações e algoritmo de Desfazer ordenado em cascata, prompts com orientação de Open Finance pelo usuário e UI personalizável).
  - Regras de segurança `firestore.rules` (escrita financeira bloqueada no cliente; único documento gravável pelo cliente é `users/{uid}/preferences/ui`; coleções OAuth internas bloqueadas), `firestore.indexes.json` e configuração em `firebase.json`.
  - Decisões **D33–D35** em `docs/DECISOES.md`, `docs/ESTRATEGIA.md` (v6), `AGENTS.md` e `tool/check_boundaries.sh` atualizados para a nova arquitetura.

- **Fase 1 — Servidor MCP remoto, OAuth 2.1 e Engine de Undo (`mcp-server/`):**
  - Servidor TypeScript em Firebase Functions v2 / Cloud Run (`mcpApi`) com endpoint Streamable HTTP `/mcp`, modo local HTTP (`npm run dev`) e `stdio` (`npm run stdio`).
  - OAuth 2.1 com PKCE, descoberta `/.well-known/oauth-authorization-server` e `/.well-known/oauth-protected-resource`, registro dinâmico `/oauth/register` e consentimento vinculado ao Firebase Auth.
  - Ferramentas MCP para leitura completa, gestão do Mês base, faturas, lançamentos, investimentos, insights e histórico com Undo em cascata ordenada (`seq` decrescente) exposto também pela callable `undoMutation`.

- **Conexão em 1 toque com Claude e ChatGPT (`ConnectAiScreen`):**
  - Tela **Conectar IA (MCP)** agora exibe apenas os botões **Abrir no Claude** (`https://claude.ai/new?q=...`) e **Abrir no ChatGPT** (`https://chatgpt.com/?q=...`), com prompt guiado que pede para a própria IA conduzir o cadastro do conector MCP (com link da página de conectores + `https://carteiraeducada.web.app/mcp`) e acompanhar até concluir.
  - Prompt também é copiado automaticamente para a área de transferência (fallback caso o app/navegador ignore `?q=`), e os 4 prompts prontos ganharam botões diretos **Claude**, **ChatGPT** e **Copiar**.
  - Abertura nativa via método `openExternalUrl` no canal existente (`MainActivity.kt` e `ios/Runner/AppDelegate.swift`), sem adicionar pacotes externos.

- **10 modos de visualização, categorizador opcional, cores granulares e playbook conversacional MCP:**
  - `AppLayoutPreset` expandido para 10 modos (`Executivo`, `Foco no Cartão`, `Radar de Categorias`, `Investidor`, `Pulso do Caixa`, `Minimalista`, `Detalhado`, `Visual`, `Envelopes / Orçamento` e `Copiloto IA`), com `showCategoryBreakdown` opcional e cores customizáveis (`#RRGGBB`) para **variâncias do mês** (`variancePositiveHex`, `varianceWarningHex`, `varianceNegativeHex`), **cartões** (`cardColors`) e **categorias** (`categoryColors`).
  - `firestore.rules` atualizado (`firestore-rules-author`) validando os 10 modos e os 6 novos campos opcionais em `users/{uid}/preferences/ui`, mantendo todos os dados financeiros 100% somente leitura pelo cliente.
  - Servidor MCP (`mcp-server/`) enriquecido com as tools `get_ui_preferences` e `update_ui_preferences`, resource `carteira://playbook-assistente`, prompt `personalizar_visual_app`, `assistantGuidance` estruturado em `get_onboarding_status` e `get_financial_overview` (funil Open Finance → Belvo → 3 últimos extratos + fatura/print do cartão, e **confirmação obrigatória antes de gravar**), além de `category` e `categoryTotals` opcionais.
  - App Flutter atualizado com `CategoryBreakdownCard`, `home_mode_sections.dart`, cores personalizadas em `CardGoalsCard`, overrides de variância em `AppColors`/`AppTheme` e tela `AppearanceScreen` completa.

- **Deploy e configuração de produção (Firebase Blaze):**
  - Registrados os apps **Android**, **iOS** e **Web** no projeto Firebase `carteiraeducada` (`android/app/google-services.json`, `ios/Runner/GoogleService-Info.plist`, `lib/firebase_options.dart` conectado em `FirebaseBootstrap`).
  - Tela de consentimento `GET /oauth/authorize` do `mcp-server` atualizada para login real via **Google** e **E-mail/senha** (Firebase Web SDK), com `publicBaseUrl` fixado em `https://carteiraeducada.web.app` e rewrite `/health` em `firebase.json`.
  - Publicados `firestore:rules`, `firestore:indexes`, Cloud Functions v2 em `southamerica-east1` (`mcpApi`, `previewUndoMutation`, `undoMutation`), política de limpeza do Artifact Registry e Hosting em `https://carteiraeducada.web.app`.

- **Fases 2 e 3 — Aplicativo Flutter 100% leitura com Firebase Auth, Firestore e UI personalizável:**
  - `FirebaseBootstrap`, `AuthService` (`FirebaseAuthService` e `DemoAuthService`), `FinanceDataSource` read-only com leitura ao vivo via `FirestoreFinanceDataSource` (`snapshots()`) e `DemoFinanceDataSource` offline.
  - Novas telas `AuthScreen` (e-mail/senha + **Entrar no Modo Demonstração**), `ConnectAiScreen` (endpoint MCP `https://carteiraeducada.web.app/mcp`, guia ChatGPT/Claude/Gemini, orientações Open Finance via Belvo por conta do usuário ou extratos/faturas e prompts copiáveis), `AiHistoryScreen` (auditoria + confirmação de Undo em cascata ordenada via `computeUndoCascade`) e `AppearanceScreen` (6 paletas de cores, 3 modos de interface `Executivo`/`Detalhado`/`Visual`, tema claro/escuro/sistema e densidade).
  - Componentes gráficos `AppAllocationBar` e `AppSparklineChart` no Design System com `AppColors.forPreset` dinâmico e simulador local de taxa/Selic em Investimentos sem escrita no banco.

### Alterado

- Todas as abas financeiras (`Início`, `Mês atual`, `Mês base`, `Investimentos`) e relatórios em `Configurações` convertidos para 100% leitura dos dados alimentados via MCP.
- `site/privacidade.html` e `lib/features/about/screens/about_screen.dart` atualizados para a arquitetura AI-first com Firebase Auth, Cloud Firestore read-only e OAuth 2.1.
- `tool/screenshots/seed_main.dart`, `tool/video/flow_main.dart` e `tool/check_boundaries.sh` atualizados para v2 (com fallback para `grep -rnE`).

### Removido

- Persistência local em SQLite/Drift (`lib/data/db/`, `finance_repository.dart`), fluxo antigo de exportação/importação JSON v1 (`lib/data/backup/`, `backup_*.dart`, `ai_prompt.dart`), `OnboardingScreen` local, bottom sheets de edição financeira manual e testes obsoletos correspondentes.

## [0.9.0] - 2026-12-11

### Adicionado

- **Ficha das lojas (rascunho):** textos em pt-BR para Google Play e App Store em `fastlane/metadata/`. O Fastfile continua sem enviar metadados (`skip_upload_metadata`).
- **Tela Sobre e política de privacidade:** em Configurações, versão, ajuda rápida e política offline (`lib/features/about/`), mais a página `site/privacidade.html` para o Firebase Hosting (publicada em https://carteiraeducada.web.app/privacidade.html, projeto Firebase `carteiraeducada`).
- **Bloqueio estilo banco com PIN e biometria:** PIN opcional de 6 dígitos (derivado com salt e SHA-256 iterado em `lib/domain/rules/app_lock_rules.dart` e salvo só no dispositivo via `flutter_secure_storage`, nunca incluído no backup JSON), suporte a digital / Face ID (`local_auth`), pausa de 30s após 5 tentativas erradas, cortina opaca no seletor de apps e seção **Segurança** em Configurações.
- **Fábrica diária de Reels (`videos/`):** projeto Remotion 4 + `edge-tts` (`pt-BR-AntonioNeural`) com identidade Dark Glass & Ouro, espelho fiel das telas e do motor de cálculo do app (`AppPhoneFrame` + `appEngine.ts` garantindo resultados 100% idênticos ao Flutter), legendas estilo karaokê sincronizadas por palavra, capa segura (`ReelCover`), fila de 14 pautas (`videos/scripts/pautas.json`), orquestrador diário (`videos/scripts/rotina_diaria.py`) e 1º vídeo piloto (`MetaCartao`).
- **Logomarca e ícones oficiais 3D (Carteira em fundo branco):** ícone nativo do app em Android (legacy + Adaptive Icon sobre `#FFFFFF`) e iOS (`AppIcon.appiconset`), nome de exibição `Carteira Educada` no Android e símbolo oficial 3D em fundo branco aplicado no `AppBrandMark`, `AppBrandLockup` e `videos/`.
- **Governança e CI:** script `tool/check_boundaries.sh` (5 regras vivas de fronteira, offline e Design System), `.github/workflows/ci.yml` e skills locais em `.agents/skills/` (`signals-audit` e `cross-review`).
- **Design System (`lib/design_system/`):** tokens de cor claro/escuro (`AppPalette` e `AppColors` derivados da marca em dourado `#F7BB32` e obsidiana `#0D1319`), espaçamentos, raios, tipografia offline (`PlusJakartaSans` em `assets/fonts/` com `tabularFigures`), tema M3 (`AppTheme.light` / `AppTheme.dark`), marca vetorial (`AppBrandMark` / `AppBrandLockup`) e componentes (`AppCard`, `AppBadge`, `TotalCard`, `CollapsibleSection`, `TotalsStrip`, `MonthHeader`, `AppSheetNotice`), além do estudo de caso em `docs/DESIGN_SYSTEM.md`.
- **Fastlane + Shorebird no Mac:** `fastlane/` (`Fastfile`, `Appfile`, `.env.example`), `shorebird.yaml`, `android/key.properties.example` e `docs/FASTLANE.md` com lanes para releases Android/iOS (faixa interna do Play e TestFlight) e patches OTA.

### Alterado

- **Identificador definitivo (D9):** `app.web.carteiraeducada` no Android (`namespace`, `applicationId` e pasta Kotlin), no iOS e no Fastlane, no lugar do provisório `com.example.carteiraeducada`. Instalações antigas viram app novo; use o backup JSON para levar os dados.
- **Alinhamento de toolchain e reatividade:** migração de `package:flutter/material.dart` para `package:material_ui/material_ui.dart`, upgrade para `signals` v7 (`SignalBuilder` no lugar de `Watch`), encapsulamento das stores com `ReadonlySignal` + `_isDisposed`, atualização do Android para Gradle `9.5.0` / AGP `9.3.1` / Kotlin `2.4.20` (built-in) e `analysis_options.yaml` com erros para `unawaited_futures`, `cancel_subscriptions`, `close_sinks` e `use_build_context_synchronously`.
- **Redesign completo das 5 abas, Onboarding e formulários:** Onboarding com identidade da marca; Hero Cards escuros para Metas dos cartões (Início), Modelo Mensal (Mês base) e Patrimônio acumulado (Investimentos); seções agrupadas em cards limpos em Mês atual, Mês base e Configurações; seletor mensal em pílula centralizada; barras de projeção com trilha e destaque dourado; e bottom sheets com espaçamento uniforme.

- `android/app/build.gradle.kts` agora lê a assinatura de release de `android/key.properties` (ou variáveis `ANDROID_KEYSTORE_*`), mantendo o fallback para chave de debug em builds locais.
- `pubspec.yaml`: versão `0.9.0+17`; `android/build/` passa a ser ignorado pelo git.
- `android/app/src/main/AndroidManifest.xml`, `AGENTS.md` e `ROADMAP.md` atualizados para refletir o uso do Shorebird (D29).

### Removido

- `codemagic.yaml` e `docs/CODEMAGIC.md` (substituídos por Fastlane + Shorebird).

## [0.8.3] - 2026-12-06

### Corrigido

- **Pagar uma fatura sem valor informado** (ou zerada) fazia o app contar a meta inteira como gasto. Agora o botão de pagar só sinaliza o pagamento: sem valor, o gasto da fatura fica em zero. Com valor informado, vale o real, como antes.

### Alterado

- `pubspec.yaml`: versão `0.8.3+16`.

## [0.8.2] - 2026-12-06

### Adicionado

- **Mudar o mês base ao ajustar:** ao salvar um valor diferente num item que vem do mês base (receita ou despesa fixa, ou anual), o app pergunta "Mudar também o mês base?". "Mudar o mês base" aplica o novo valor a partir do mês do lançamento; "Só neste mês" mantém o ajuste só ali; "Cancelar" não salva. Não pergunta se o valor não mudou, ao mover para outro mês, nem em avulsos e faturas.

### Alterado

- **Início:** cada cartão em "Metas dos cartões" ganhou um círculo para marcar a fatura como paga (e desfazer) com um toque, sem abrir o painel.
- `pubspec.yaml`: versão `0.8.2+15`.

## [0.8.1] - 2026-12-06

### Corrigido

- **Gasto previsto mudava ao confirmar um item previsto** num mês que já passou. A 0.8.0 tirava dos totais o que veio do mês base e ainda estava previsto num mês passado, então cada OK somava de volta. Os totais voltam a contar o previsto, e confirmar um item no mesmo valor só muda "Receita − gasto até agora".

### Alterado

- Receita ou despesa fixa aplicada a um mês que já passou entra **removida do mês**. Ela só vale depois que a pessoa a traz de volta ("Voltar para o mês") e confirma.
- `pubspec.yaml`: versão `0.8.1+14`.

## [0.8.0] - 2026-12-05

### Adicionado

- **Renda passiva em valores de hoje:** na projeção, cada horizonte mostra a renda passiva nominal e também a de hoje (e o patrimônio de hoje), descontando uma inflação fixa de 4,5% ao ano (`projectionInflationBps`).
- **Receita e despesa fixa a partir de um mês anterior:** "Aplicar a partir de" passa a listar os meses desde o primeiro. Num mês que já passou, o item entra removido do mês e só vale depois de confirmado (ajustado na 0.8.1).
- **CI/CD:** `codemagic.yaml` com os workflows `android-release` (Play, faixa interna) e `ios-release` (TestFlight), manuais, e `docs/CODEMAGIC.md` com as pendências externas.
- **Publicador de vídeos:** `tools/instagram/publicar_reel.py` publica Reels no @carteiraeducada pela Graph API, e `docs/INSTAGRAM.md`.

### Corrigido

- **Safe area:** os formulários em folha (`showFormSheet`) ficavam sob os botões de navegação do Android. Agora respeitam a área segura.

### Alterado

- O release do Android assina com a keystore do Codemagic quando as variáveis `CM_KEYSTORE_*` existem; sem elas, segue com a chave de debug.
- `pubspec.yaml`: versão `0.8.0+13`.

## [0.7.4] - 2026-12-04

### Removido

- **Dia e data de pagamento:** nenhum item pede mais dia (despesas e receitas fixas, anuais, cartões, avulsos, rendimentos e prejuízos, e o painel de mover para outro mês). O dia em que a pessoa paga não entra em cálculo, ordem ou alerta. Cada conta fica no mês dela.
- **Alerta de "data passada"** (texto, cor e ícone vermelhos) e `lib/domain/rules/month_pendencies.dart`.

### Alterado

- Nos campos de nome/descrição há uma dica: quem quiser pode anotar o vencimento ali, e isso não entra nas contas.
- **Arquivo v3:** sem `dia` e `diaPagamento`. As instruções para a IA deixam de pedir o dia. Arquivos antigos com esses campos ainda entram, sem aviso, e os campos são ignorados.
- Banco sem migração: as colunas `day` e `paymentDay` ficam sem uso (a limpeza está no `ROADMAP.md`).
- `pubspec.yaml`: versão `0.7.4+12`.

## [0.7.3] - 2026-12-04

### Adicionado

- **Mês atual:** "Receitas totais" acima das receitas e "Despesas gerais" acima das despesas, só com o valor (as faturas ficam de fora, como no Início).

### Alterado

- **A meta de investimento mensal não é mais digitada.** É a "Sobra para investir" do Mês base, calculada. A projeção usa esse valor (zero, se não sobrar nada). O valor antigo guardado nos arquivos continua sendo lido e é ignorado.
- **Investimentos** mostra só o valor investido, rendimentos, prejuízos e a projeção. Saíram as linhas de receitas, despesas e faturas.
- `pubspec.yaml`: versão `0.7.3+11`.

### Removido

- Seção "Meta de investimento" do Mês base.

## [0.7.2] - 2026-12-03

### Alterado

- **Início:** "Despesas gerais" e "Receitas totais" mostram só o valor, sem expandir.
- **Os cartões do mês ficam só no Início.** Tocar num cartão atualiza o valor da fatura, marca como paga (ou desfaz) e remove do mês. Antes, pagar e remover ficavam no Mês atual.
- **Mês atual** mostra só receitas previstas, receitas avulsas, despesas previstas e despesas avulsas. Despesa paga no cartão não aparece mais ali, porque já está na fatura. Nenhum total muda.
- `pubspec.yaml`: versão `0.7.2+10`.

### Removido

- Total geral no topo do Mês atual (continua no Mês base).
- Opção de pagar no cartão ao lançar uma despesa avulsa.

## [0.7.1] - 2026-12-03

### Adicionado

- **Mês atual e Mês base:** cada seção mostra o total no cabeçalho e pode ser recolhida e expandida. No topo, um total geral com receitas, cartões, despesas e o que sobra.

### Alterado

- A aba **Mês** agora se chama **Mês atual**.
- **Investimentos** mostra as faturas pagas separadas das despesas executadas.
- `pubspec.yaml`: versão `0.7.1+9`.

### Corrigido

- **Cartão não é mais tratado como despesa fixa.** As faturas saíram de "Despesas previstas" (Mês atual) e de "Despesas gerais" (Início) e têm seção e total próprios. O resumo do mês continua contando as faturas, agora como faturas, e os saldos não mudam.
- **Esquema Drift v5:** despesa fixa que era um cartão ("Cartão X", "Fatura do cartão X" ou "Fatura X", se X for um cartão cadastrado) passa para os cartões, com o histórico e os lançamentos. Nada é apagado. Se o mesmo cartão já estava cadastrado, ele aparece duas vezes e um dos dois pode ser encerrado.
- A importação faz a mesma separação e avisa no resumo. O arquivo v3 explica a diferença para a IA.
- Em Mês base, a despesa paga no cartão não soma de novo, porque já está na fatura.

## [0.7.0] - 2026-12-03

Reorganização do app. Plano e regras: `docs/REORGANIZACAO_0_7.md`.

### Adicionado

- **Aba Mês:** receitas e despesas previstas e avulsas, para ajustar, marcar como executadas ou remover só daquele mês.
- **Aba Mês base:** cartões com meta, despesas fixas, receitas fixas e meta de investimento mensal.
- **Investimentos:** navegação mensal, prejuízos e projeção de patrimônio e renda passiva em 1, 5, 10, 20 e 30 anos, com taxa editável e o botão "Atualizar Selic".
- **Valor investido inicial** com mês e ano.
- **Formato v3 do arquivo**, com os meses anteriores e os próximos 12. Mudar um item fixo no arquivo atualiza o previsto dos meses seguintes.
- Permissão de internet no Android, usada só pelo botão "Atualizar Selic".

### Alterado

- **Início** tem quatro cards expansíveis, e só o valor atual das faturas é editável.
- **O valor investido é calculado** pelo que foi executado em cada mês.
- Fatura em aberto conta no gasto previsto pelo maior valor entre a meta e o valor atual.
- Os arquivos v1 e v2 continuam aceitos e são convertidos.
- **Esquema Drift v4:** o que estava previsto em mês fechado vira executado, e o resultado desses meses não muda.
- `pubspec.yaml`: versão `0.7.0+8`.

### Corrigido

- Editar um item anual pago no cartão não apaga mais o cartão dele.
- Os nomes das abas cabem em uma linha.

### Removido

- Fechamento do mês, conferência de saldo e reabertura.
- "Somar compra", mover a fatura e mudar o dia de pagamento dela no mês.
- Opções de depósito e saque em itens novos. Os que já existem continuam.

## [0.6.1] - 2026-12-03

### Alterado

- **Qualquer relatório pode ser excluído**, inclusive o "Relatório padrão". Se era o ativo, o primeiro dos outros passa a ser.
- **Excluir o único relatório apaga todos os dados do app.** Um aviso forte pede confirmação; depois, fica um "Relatório padrão" novo e vazio, e o app volta ao assistente inicial.
- `pubspec.yaml`: versão `0.6.1+7`.

## [0.6.0] - 2026-12-03

Relatórios: cada um é uma estrutura completa e isolada do app. Importar um arquivo sempre cria um relatório novo.

### Adicionado

- **Relatórios em Configurações:** lista com o ativo marcado. Tocar troca o relatório das 5 abas. Dá para renomear e excluir (o padrão não pode ser excluído). O nome do ativo aparece no Início.
- **Esquema Drift v3**, com migração testada: os dados que já existiam viram o "Relatório padrão".
- O arquivo exportado leva o nome do relatório (`nomeRelatorio`), que também é a sugestão de nome do arquivo.

### Alterado

- **Importar cria um relatório novo**, com o nome do arquivo e só com o conteúdo dele. Nome repetido ganha um sufixo. Depois, o app pergunta se a pessoa quer usá-lo como ativo.
- A prévia de diferenças virou um **resumo do relatório** que vai ser criado, com a quantidade de itens de cada seção e os avisos.
- Os lançamentos do arquivo prevalecem sobre o mês base. O app só cria os que faltam do mês atual em diante.
- As instruções para a IA pedem o arquivo completo, com todas as seções e itens.
- A data do último backup e o lembrete de 30 dias são de cada relatório.
- `pubspec.yaml`: versão `0.6.0+6`.

### Removido

- Mescla e comparação do arquivo com os dados atuais, e a cópia automática antes de importar (nada mais é sobrescrito).

## [0.5.0] - 2026-12-03

Um arquivo só para backup, restauração e conversa com a IA que a pessoa já usa. O app continua 100% offline.

### Adicionado

- **Formato v2 do arquivo** (`lib/domain/rules/backup_schema.dart` e `backup_codec.dart`): chaves em português, instruções para a IA e todas as seções com a descrição dos campos, mesmo vazias.
- **Prévia da importação** (`backup_import.dart` e `import_preview_screen.dart`): mostra itens novos, alterados e removidos, avisos e meses que serão reabertos. Nada é gravado antes da confirmação.
- **Importação tolerante:** seção ausente mantém os dados atuais, campo desconhecido vira aviso e texto em volta do JSON é ignorado. Valor, dia, mês ou id inválido recusa o arquivo, com a lista de erros pronta para copiar para a IA.
- Cartões e itens fixos novos do arquivo já entram no mês atual. Mês fechado que não bate mais com os dados é reaberto.
- 23 novos testes (total de 114).

### Alterado

- Configurações: a seção de backup explica os dois usos do arquivo e aceita também `.txt`.
- O backup antigo (v1, do app 0.3.0 e 0.4.0) continua aceito e passa pela mesma prévia.
- `pubspec.yaml`: versão `0.5.0+5`.

## [0.4.0] - 2026-12-03

Ajustes do teste do Neto no iPhone: valores com máscara de moeda, cartões ilimitados, onboarding de um campo e Início com foco nas metas dos cartões.

### Adicionado

- **Máscara de moeda** (`lib/features/shared/widgets/money_field.dart`): os centavos são preenchidos automaticamente (1, 2, 3, 4 → R$ 0,01, R$ 0,12, R$ 1,23, R$ 12,34), apagar desfaz da direita e o teclado é numérico. É o único campo de valor do app.
- **Metas dos cartões no topo do Início:** barra geral (gasto de todos os cartões contra a soma das metas) e uma barra por cartão, com alerta a partir de 80% e acima da meta. Sem cartão ou meta, um convite leva ao cadastro.
- Testes da máscara de moeda, das regras de meta, do onboarding e do novo Início (total de 91).

### Alterado

- **Onboarding** pede só o valor investido inicial e entra no app. O primeiro mês é o atual e continua editável em Configurações.
- `pubspec.yaml`: versão `0.4.0+4`.
- iOS: versão mínima 14.0 e time de assinatura.

### Removido

- Limite de 5 cartões e o contador de caracteres no cadastro do cartão.
- Cadastro de receitas, despesas e cartões no onboarding (continua em Configurações).

## [0.3.0] - 2026-11-30

Segunda fatia do MVP: onboarding, backup JSON, vigência do mês base (D6), pagamento que passa para outro mês, deslizar para confirmar, pendências no Início e exclusão de rendimento.

### Adicionado

- **Onboarding no primeiro uso** (`lib/features/onboarding/`): assistente em 4 passos (saldo inicial do investimento, receitas fixas, cartões com meta e dia de pagamento, e despesas fixas com suporte a "paga no cartão X"), editável depois e com opção de pular.
- **Backup em JSON (D8)** (`lib/domain/rules/backup_codec.dart`, `lib/data/backup/`): exportação completa (`schemaVersion`, `appVersion`, `exportedAt` e todas as tabelas) pela folha de compartilhamento do sistema (`share_plus`), restauração a partir de arquivo (`file_picker`) com validação de formato/versão, resumo, confirmação e cópia de segurança automática antes de sobrescrever, além de lembrete discreto após 30 dias.
- **Vigência no mês base (D6)** (`lib/domain/rules/base_versioning.dart`, tabelas `recurring_versions`, `annual_versions` e `card_versions`): toda edição/encerramento do mês base pergunta "Aplicar a partir de:" (padrão: mês atual ou primeiro mês aberto), sem alterar meses anteriores nem meses fechados.
- **Pagamento que passa para outro mês** (`lib/domain/rules/entry_move.dart` e `referenceMonthKey`): mover receita, despesa ou fatura para o mês seguinte (ou voltar para a origem) sem regerar no mês original, permitindo dois pagamentos do mesmo item no mês de destino e reabrindo meses fechados afetados.
- **Deslizar para confirmar** nas listas (Receitas, Despesas e Pendências no Início) via `Dismissible` com `confirmDismiss`.
- **Pendências e virada de mês no Início (D5)** (`lib/domain/rules/month_pendencies.dart`): lista de pendências do mês com destaque para itens com data passada, confirmação rápida e aviso de meses anteriores não fechados com atalho para abrir o mês; deslize lateral no cabeçalho do mês.
- **Excluir rendimento lançado** no extrato de Investimentos, com confirmação e aviso de reabertura quando o mês estiver fechado; campo opcional de observação ao lançar rendimento.
- Esquema Drift v2 com migração v1 → v2 testada.
- 33 novos testes (total de 82): regras novas (vigência D6, mover pagamento, pendências/virada D5, validação/codec de backup D8), repositório + migração v1 → v2 + ida e volta de backup, e widget tests das telas principais (onboarding, pendências, deslizar para confirmar, mover mês, D6, exclusão de rendimento, backup JSON e fatura).
- Dependências offline: `share_plus` e `file_picker` (sem permissão `INTERNET`).

### Alterado

- Decisões marcadas como definitivas no `ROADMAP.md`, `docs/ESTRATEGIA.md` e `AGENTS.md`:
  - **D4 ✅**: sem controle de parcelas no MVP (fica para a v1.1);
  - **D5 ✅**: virada de mês abre no mês atual, gera meses sem uso e avisa no Início sobre meses anteriores não fechados;
  - **D6 ✅**: edições no mês base perguntam "Aplicar a partir de:" com vigência por versão, sem alterar meses anteriores;
  - **D8 ✅**: backup completo em JSON pela folha de compartilhamento e restauração com validação e confirmação;
  - **D9 🔶**: identificador definitivo do app segue pendente.
- `pubspec.yaml`: versão `0.3.0+3`.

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
