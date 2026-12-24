# Carteira Educada — Regras do Projeto

Vale para qualquer IA (Claude Code, Antigravity, Cursor). **Responda sempre em português.**

## Regras obrigatórias

- **Pode fazer sem pedir ok** (pedido do Neto em 2026-12-24): merge na main, `git push` e deploy do servidor, do site e das regras. Valide antes, confira no ar, avise e registre como voltar.
- **Não faça sem aprovação do Neto:** criação de repositório remoto, publicação em lojas (TestFlight, faixas de teste, OTA), ligar cobrança ou criptografia por usuário (KMS), migração de dados ou exclusões (arquivos, branches, dados, recursos).
- Estas regras prevalecem sobre a regra de "entrega completa" do workspace (`../AGENTS.md`).
- Commit local só com os arquivos que você mudou na entrega. WIP de outra sessão, IA ou do Neto fica de fora.

## Visão do projeto

App de organização financeira mensal **AI-first via MCP** (`docs/ARQUITETURA_MCP.md`, `docs/ESTRATEGIA.md`). Toda a entrada e edição de dados financeiros acontece na conversa com a IA externa (ChatGPT, Claude ou Gemini) conectada ao servidor **MCP remoto** (`mcp-server/`, Cloud Functions v2 / Cloud Run + OAuth 2.1 + Firebase Auth), que grava transacionalmente no **Cloud Firestore** (incluindo orientações de Open Finance pelo próprio usuário via Belvo ou envio de extratos/faturas dos últimos meses).

O aplicativo Flutter atua como painel visual **100% somente leitura** dos dados financeiros em tempo real (`snapshots()`), com o Início personalizável, troca de cores/temas (`users/{uid}/preferences/ui`) e o **Histórico da IA** com **Desfazer (Undo) ordenado em cascata** (via Cloud Function `undoMutation`).

> **Transição em andamento (Fases 0–4):** o código atual em `lib/` ainda está sendo migrado do armazenamento local Drift (v0.9.0) para Firebase Auth + Firestore Read-Only + `mcp-server/`. As regras financeiras puras em `lib/domain/` permanecem a fonte de verdade para os cálculos.

### As 5 abas

1. **Início:** fala sempre de agora, sem mês nem data. É uma lista de **analisadores** (D45): cada card traz uma leitura curta e abre a sua página, com o botão "Organizar com a IA". Só as páginas de receitas, cartões, contas, avulsas e categorias deixam ver outros meses, sem mudar as outras abas. A pessoa esconde e muda a ordem. O **Resumo do mês**, que diz se há **depósito** ou **saque** previsto, fica na página "Para investir".
2. **Mês atual:** a verdade do mês, em dois cards: **Receitas** e **Despesas**, cada um com realizado e esperado, separando o que estava previsto no Mês base do que não estava. **Nenhuma meta de cartão aparece aqui** (D46): há uma linha por banco com o valor real da fatura, e os cartões sem banco ficam juntos. As **despesas avulsas** são uma linha só. O previsto que ainda não aconteceu aparece sem check. Cada despesa abre o seu detalhamento. No fim, o **Saldo atual** (receitas realizadas − despesas realizadas).
3. **Mês base:** o modelo de cada mês: receitas fixas e despesas, com a soma das metas dos cartões como **uma só despesa** (a meta de cada cartão aparece no analisador Cartões). **Itens anuais não aparecem aqui**, só no mês em que ocorrem. A meta de investimento mensal não é digitada: é a "Sobra para investir" (receitas − cartões − despesas), calculada.
4. **Investimentos:** o **valor atual investido**, total e por banco, o histórico (último valor informado em cada mês) e, bem separada, a **projeção**, que investe por mês a sobra do Mês base.
5. **Configurações:** aparência, analisadores do Início, conexão com a IA, segurança e conta.

Mês atual e Investimentos dividem o mês selecionado, com navegação livre para o passado e o futuro. As abas são iguais para todos; só o Início é personalizável.

Em Mês atual e Mês base, cada seção mostra o total no cabeçalho e pode ser recolhida (começa expandida).

### Regras de negócio definidas pelo Neto

- **Cartão não é despesa fixa.** Cartão tem meta (Mês base) e fatura (Mês atual). A fatura soma no gasto do mês **como fatura**, nunca dentro de um total ou de uma lista de despesas (`MonthSummary`: `expensesCents` e `invoicesCents`). Cartão que chega como despesa fixa num arquivo vai para os cartões (`card_expenses.dart`).
- A fatura do cartão é **um pagamento como qualquer outro**: paga 1 vez no mês e **conta no mês em que é paga**. Não há lógica de fechamento da fatura.
- **O dia do pagamento é só informativo (D39).** Cada conta está amarrada ao mês, e o dia em que a pessoa paga (`paidOn`, opcional, informado pela IA) só aparece no detalhamento da despesa: não entra em cálculo, em alerta de "data passada" nem na ordem do Mês atual. Sem dia gravado, o app mostra "Dia não informado"; a data nunca é presumida. O vencimento (`dueDay`, D42) é opcional, só em item fixo, e serve apenas para avisar no Início. As colunas `day` e `paymentDay` do banco ficam sem uso, e os arquivos antigos que trazem `dia` e `diaPagamento` são lidos e esses campos, ignorados.
- **Receita ou despesa fixa pode começar num mês que já passou** ("Aplicar a partir de" lista os meses desde o primeiro). Nos meses passados ela entra **removida do mês** e só vale depois que a pessoa a traz de volta e confirma. O que já estava previsto num mês passado continua contando no gasto previsto: **confirmar um previsto só muda "Receita − gasto até agora"**, nunca o previsto.
- **Ajustar o valor de um item que vem do mês base** (fixo ou anual) pergunta se o mês base também muda, a partir do mês do lançamento.
- A projeção mostra a **renda passiva nominal e em valores de hoje**, com inflação fixa de 4,5% ao ano.
- **O valor investido é sempre o último valor informado** pela pessoa à IA (`update_investment_balance`), total e por banco (D36). Receitas, despesas, faturas e rendimentos **não** mudam esse valor, e não existe valor inicial. Cada mês guarda o último valor informado nele. Projeção nunca é mostrada como valor investido.
- Itens anuais entram **inteiros** no mês deles.
- **Não existe "reserva de emergência"** no app.
- **Fatura em aberto:** o valor informado é parcial, então o gasto previsto usa o maior entre a meta e o valor atual. **Mesmo depois de paga, a previsão do mês usa o maior entre a meta e o valor pago** (D36); o realizado e o Saldo atual usam o valor pago. **Pagar uma fatura sem valor informado a deixa em zero**: o botão de pagar só sinaliza o pagamento, a meta nunca vira gasto.
- **Todo mês pode ser editado**, inclusive passados e futuros. A pessoa pode programar receitas e despesas futuras; um mês futuro editado passa a ser gravado.
- **O app é o mais livre possível.** Não crie travas como "mês futuro só leitura".
- **Conta única:** o app não cria nem troca relatórios. Tudo fica no relatório padrão da conta.
- **Quem decide como lançar é o servidor (D47):** item fixo pendente correspondente é marcado sozinho, receita fixa em partes soma no mesmo item, o resto do caixa é avulsa (ou receita fora do previsto) e cartão nunca vira avulsa. A IA grava direto e resume no fim; confirmação antes só na configuração inicial e em mudanças do Mês base ou das metas.
- **Conta fixa paga de novo** no mês entra como avulsa e gera a pergunta: o mesmo pagamento, duplicada ou adiantada. **Conta adiantada** conta no mês em que foi paga e aparece como já paga, com valor zero, no mês dela (D41).
- **A IA só pergunta o que o servidor listar em `questions` (D48):** conta fixa paga de novo, vencimento (uma vez por conta) e receita fora do previsto relevante. Não crie outras perguntas.
- **App gratuito.** A cobrança é só do MCP, a partir do 3º período de 30 dias (D38), e o app não menciona a compra.

### Regras vindas da planilha

- O status executado **não filtra a soma** do mês; o que foi removido do mês fica fora.
- Previsão do mês: receitas − despesas − faturas (previstas e imprevistas). Depósito ou saque do investimento não entra: ele é o próprio resultado.
- Despesa marcada como **"paga no cartão X"** é detalhe da fatura e **não soma de novo** no caixa.
- O total das faturas é calculado, não é um lançamento extra.
- O conjunto de cartões (apelido e final) pode mudar durante o ano.
- O mês aceita itens avulsos **sem alterar o mês base**. **Toda despesa do caixa que não é fixa nem anual é avulsa** (D39); o servidor MCP garante isso ao gravar.

Detalhes, decisões (D1–D50) e escopo: `docs/REORGANIZACAO_0_7.md`, `docs/ESTRATEGIA.md` e `docs/DECISOES.md`.

## Stack

- Flutter (Dart), somente **iOS e Android**. Toolchain de referência: **Flutter 3.50.2 / Dart 3.14** (`sdk: ^3.14.0`), **Gradle 9.5.0**, **AGP 9.3.1** e **Kotlin 2.4.20** (built-in Kotlin).
- **Imports de UI:** usar `package:material_ui/material_ui.dart` (`package:flutter/material.dart` está depreciado desde o Flutter 3.47).
- **Design System:** tokens, tema claro/escuro e componentes ficam em `lib/design_system/` (`docs/DESIGN_SYSTEM.md`). Não use cores hardcoded (`Colors.green`, `Colors.amber`, etc.) em `lib/features/`; consuma `context.appColors` e `AppPalette`.
- **Arquitetura AI-First & Rede (em transição para v2):**
  - Escrita financeira exclusiva via servidor **MCP remoto** (`mcp-server/`, TypeScript, Cloud Functions v2 / Cloud Run + OAuth 2.1) gravando no **Cloud Firestore**; as `firestore.rules` bloqueiam escrita financeira pelo cliente (exceto `users/{uid}/preferences/ui`, de tema/cores/UI).
  - No app Flutter: apenas Firebase oficial (`firebase_core`, `firebase_auth`, `cloud_firestore`, `cloud_functions`), consulta à Selic do Banco Central (`lib/data/selic/selic_client.dart`) e engine OTA do Shorebird (`shorebird.yaml`). **Proibido** adicionar pacotes de telemetria, analytics, anúncios, crash report remoto, fontes baixadas em tempo de execução ou clientes HTTP genéricos (`http`, `dio`).
- **Estado: signals v7** (D1). Pacote `signals` (`^7.1.0`), importado como `package:signals/signals_flutter.dart`.
  - Use `SignalBuilder(builder: (context) => ...)` — **proibido** `Watch(...)`, `.watch(context)`, `.unwatch()` e `SignalsMixin`.
  - Stores em `lib/features/<aba>/store/` mantêm signals privados (`signal(...)`) expostos apenas como `ReadonlySignal` (`.readonly()`), guardam `_isDisposed` antes de mutar após `await`, usam `computed(...)` para derivações, `batch()` em múltiplas escritas e encerram `StreamSubscription`/`EffectCleanup` no `dispose()`.
  - Injeção de dependência com `GetIt` em `lib/app/setup.dart`. **Proibido:** Riverpod, Provider, Bloc e `ChangeNotifier` para estado global.
- **Persistência (em migração da v0.9.0 → v2):** atualmente Drift (SQLite) em transição para **Cloud Firestore (somente leitura)** + `firebase_auth` + `cloud_functions` (para `undoMutation`), conforme `docs/ARQUITETURA_MCP.md`. Enquanto o Drift permanecer durante a migração, rode `dart run build_runner build --force-jit` se alterar tabelas.
- Pacote Dart: `carteira_educada`.
- Identificador **definitivo** no Android e no iOS: `app.web.carteiraeducada` (D9, de `carteiraeducada.web.app`). Não muda depois de publicado: não troque sem o Neto.

## CI/CD e vídeos

- `fastlane/Fastfile`, `shorebird.yaml` e `docs/FASTLANE.md`: builds de release e patches OTA locais no Mac com **Fastlane + Shorebird** (faixa interna do Google Play e TestFlight no iOS), substituindo o Codemagic.
- `.github/workflows/ci.yml`: verifica fronteiras, análise estática e testes a cada push/PR em `main`.
- `tools/instagram/publicar_reel.py` publica Reels no @carteiraeducada (`docs/INSTAGRAM.md`). Sempre pede confirmação antes de publicar. Fora do app, que segue offline.

## Convenções e Governança

- Código (identificadores) em inglês. Textos da interface, documentação e commits em português.
- Interface em pt-BR, valores em reais (R$) e datas no formato brasileiro.
- Dinheiro é sempre **inteiro em centavos**, nunca `double` (só a taxa da projeção é fracionária, e o saldo volta para centavos a cada mês). Todo campo de valor usa o `MoneyField`.
- Regras de cálculo (totais, fatura vs. meta, valor investido, projeção) ficam em Dart puro em `lib/domain/rules/`, sem Flutter e sem Drift, separadas dos widgets e cobertas por testes em `test/domain/`.
- Arquivos em `snake_case`, classes em `PascalCase`. Lints configurados em `analysis_options.yaml` (com `unawaited_futures`, `cancel_subscriptions`, `close_sinks`, `use_build_context_synchronously` como erro).
- Commits no padrão Conventional Commits.
- Atualize o `CHANGELOG.md` a cada entrega e registre mudanças de decisão em `docs/DECISOES.md`.

### Como criar uma nova regra

Nenhuma regra entra por antecipação. Toda regra automatizada só nasce quando **(a)** um erro real aconteceu e pode se repetir, ou **(b)** uma decisão arquitetural/produto precisa de proteção automática — e declara 4 campos: *Problema observado*, *O que garante*, *Custo* e *Condição de remoção*. Regra que gera mais exceções do que detecções é removida.

### Regras Vivas (`tool/check_boundaries.sh`)

| # | Regra | Problema observado | O que garante | Custo | Condição de remoção |
|---|---|---|---|---|---|
| **R1** | `lib/core/` e `lib/domain/` são Dart puro (sem Flutter, `material_ui`, Drift, Signals ou `features/`/`data/`) | Acoplamento de regra de negócio com UI/banco | Regras testáveis em Dart puro sem `WidgetTester` ou SQLite | grep no CI, ~0,1s | Invariante permanente do projeto |
| **R2** | `lib/design_system/` não importa `data/` ou `db/` | Acoplamento visual com persistência | Componentes reutilizáveis e independentes de banco | grep no CI | Deixar de existir `lib/design_system/` |
| **R3** | Contrato de rede e privacidade: proibido pacotes de telemetria/analytics/crash/anúncios, clientes HTTP genéricos (`http`, `dio`) e fontes remotas em `lib/`; `HttpClient` só em `lib/data/selic/` | Adição acidental de SDK com rastreamento, telemetria ou cliente HTTP arbitrário | Privacidade garantida (permitidos apenas Firebase oficial Auth/Firestore/Functions, Selic e Shorebird) | grep no CI | Invariante permanente do projeto |
| **R4** | Toolchain atual: proibido `package:flutter/material.dart` e API legada `Watch(` do `signals` v6 | Uso misto de API depreciada após upgrade para Flutter 3.50 / signals v7 | Código uniforme e sem `deprecated_member_use` | grep no CI | Upgrade futuro de API |
| **R5** | Proibido `Colors.(green\|amber\|red\|orange)` hardcoded em `lib/features/` | Baixo contraste em dark mode antes do Design System (2026-12-09) | Todas as telas respeitam `AppColors` nos temas claro e escuro | grep no CI | Se o Design System for removido |

## Skills do Projeto

Consultar em `.agents/skills/` conforme a tarefa:
- `signals-audit`: auditar reatividade (`signals` v7), ciclo de vida de stores/subscriptions e performance.
- `cross-review`: revisão cruzada independente do `git diff` antes de fechar entregas relevantes.

## Validação

Antes de qualquer commit, todos os portões precisam passar:

```bash
./tool/check_boundaries.sh
dart analyze --fatal-infos --fatal-warnings
flutter test
```

Se `flutter` / `dart` não estiverem no PATH: `export PATH="$HOME/src/flutter/bin:$PATH"`.
