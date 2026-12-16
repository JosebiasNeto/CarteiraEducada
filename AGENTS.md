# Carteira Educada — Regras do Projeto

Vale para qualquer IA (Claude Code, Antigravity, Cursor). **Responda sempre em português.**

## Regras obrigatórias

- **Não faça sem aprovação do Neto:** `git push`, criação de repositório remoto, deploy, publicação (lojas, TestFlight, faixas de teste, OTA) ou exclusões (arquivos, branches, dados, recursos).
- Estas regras prevalecem sobre a regra de "entrega completa" do workspace (`../AGENTS.md`), que manda fazer push e deploy automaticamente.
- Commit local só com os arquivos que você mudou na entrega. WIP de outra sessão, IA ou do Neto fica de fora.

## Visão do projeto

App de organização financeira mensal, baseado na planilha **Carteira Educada**. O usuário monta um **mês base** (receitas e despesas recorrentes e **cartões, sem limite de quantidade**, cada um com meta), o app gera cada mês, e o usuário marca o que foi **executado**. O valor investido é calculado a partir disso.

### As 5 abas

1. **Início:** metas dos cartões, despesas gerais e receitas totais (só o nome e o valor, sem expandir) e resumo do mês. **Só as faturas são editáveis aqui:** valor atual, marcar como paga e remover do mês.
2. **Mês atual:** só quatro seções: receitas previstas, receitas avulsas, despesas previstas e despesas avulsas. É aqui que se edita, adiciona, remove e marca como executado. **Nenhuma referência a cartões:** nem faturas, nem despesas pagas no cartão.
3. **Mês base:** o modelo de cada mês: cartões com meta, despesas fixas, receitas fixas. A meta de investimento mensal não é digitada: é a "Sobra para investir" (receitas − cartões − despesas), calculada.
4. **Investimentos:** só o valor investido no mês, rendimentos, prejuízos e a projeção. Nada de receitas ou despesas ali. A projeção investe por mês a sobra do Mês base.
5. **Configurações:** **valor investido inicial** (com mês e ano), despesas e receitas anuais, **relatórios** e arquivo de backup.

Início, Mês atual e Investimentos dividem o mês selecionado, com navegação livre para o passado e o futuro.

Mês atual mostra "Receitas totais" e "Despesas gerais" acima das seções de cada grupo. Em Mês atual e Mês base, cada seção mostra o total no cabeçalho e pode ser recolhida (`CollapsibleSection`, começa expandida).

### Regras de negócio definidas pelo Neto

- **Cartão não é despesa fixa.** Cartão tem meta (Mês base) e fatura (Início). A fatura soma no gasto do mês **como fatura**, nunca dentro de um total ou de uma lista de despesas (`MonthSummary`: `expensesCents` e `invoicesCents`). Cartão que chega como despesa fixa num arquivo vai para os cartões (`card_expenses.dart`).
- A fatura do cartão é **um pagamento como qualquer outro**: paga 1 vez no mês e **conta no mês em que é paga**. Não há lógica de fechamento da fatura.
- **Não existe dia nem data de pagamento.** Cada conta está amarrada ao mês, e o dia em que a pessoa paga não entra em nada (nem em cálculo, nem em ordem, nem em alerta de "data passada"). Quem quiser anota o vencimento no nome/descrição do item. As colunas `day` e `paymentDay` do banco ficam sem uso, e os arquivos antigos que trazem `dia` e `diaPagamento` são lidos e esses campos, ignorados.
- **Receita ou despesa fixa pode começar num mês que já passou** ("Aplicar a partir de" lista os meses desde o primeiro). Nos meses passados ela entra **removida do mês** e só vale depois que a pessoa a traz de volta e confirma. O que já estava previsto num mês passado continua contando no gasto previsto: **confirmar um previsto só muda "Receita − gasto até agora"**, nunca o previsto.
- **Ajustar o valor de um item que vem do mês base** (fixo ou anual) pergunta se o mês base também muda, a partir do mês do lançamento.
- A projeção mostra a **renda passiva nominal e em valores de hoje**, com inflação fixa de 4,5% ao ano.
- **O valor investido nunca é editado direto.** Ele é o valor inicial + receitas **executadas** − despesas **executadas** − faturas **pagas** + rendimentos − prejuízos. Não existe fechamento do mês.
- Itens anuais entram **inteiros** no mês deles.
- Existe **um saldo único chamado "Investimento"**. **Não existe "reserva de emergência"** no app.
- **Prejuízo** é lançado em Investimentos, como o rendimento.
- **Fatura em aberto:** o valor informado é parcial, então o gasto previsto usa o maior entre a meta e o valor atual. **Depois de paga, vale o real**, mesmo abaixo da meta. **Pagar uma fatura sem valor informado a deixa em zero**: o botão de pagar só sinaliza o pagamento, a meta nunca vira gasto.
- **Todo mês pode ser editado**, inclusive passados e futuros. A pessoa pode programar receitas e despesas futuras; um mês futuro editado passa a ser gravado.
- **O app é o mais livre possível.** Não crie travas como "mês futuro só leitura".
- **Relatórios:** cada um é uma estrutura completa e isolada do app, e as abas mostram o ativo. Importar **sempre cria um relatório novo**; relatórios nunca se mesclam. Qualquer relatório pode ser excluído, inclusive o padrão. Se era o ativo, outro passa a ser. Excluir o **único** apaga todos os dados do app: exige um aviso forte e confirmação, e deixa um "Relatório padrão" novo e vazio. O app nunca fica sem relatório.
- App **pago direto** (~R$ 19,90) na Play Store e na App Store, **sem teste grátis e sem compras no app**.

### Regras vindas da planilha

- O status executado **não filtra a soma** do mês; o que foi removido do mês fica fora.
- Resumo do mês: receita prevista − gasto até agora, e receita prevista − gasto previsto.
- Despesa marcada como **"paga no cartão X"** é detalhe da fatura e **não soma de novo** no caixa.
- O total das faturas é calculado, não é um lançamento extra.
- O conjunto de cartões (apelido e final) pode mudar durante o ano.
- O mês aceita itens avulsos **sem alterar o mês base**.

Detalhes, decisões (D1–D31) e escopo: `docs/REORGANIZACAO_0_7.md`, `docs/ESTRATEGIA.md`, `docs/DECISOES.md` e o quadro `carteiraeducada` no Trello.

## Stack

- Flutter (Dart), somente **iOS e Android**. Toolchain de referência: **Flutter 3.50.2 / Dart 3.14** (`sdk: ^3.14.0`), **Gradle 9.5.0**, **AGP 9.3.1** e **Kotlin 2.4.20** (built-in Kotlin).
- **Imports de UI:** usar `package:material_ui/material_ui.dart` (`package:flutter/material.dart` está depreciado desde o Flutter 3.47).
- **Design System:** tokens, tema claro/escuro e componentes ficam em `lib/design_system/` (`docs/DESIGN_SYSTEM.md`). Não use cores hardcoded (`Colors.green`, `Colors.amber`, etc.) em `lib/features/`; consuma `context.appColors` e `AppPalette`.
- **Offline, com duas exceções técnicas/pontuais:** o botão **"Atualizar Selic"** (Investimentos) lê a taxa na API pública do Banco Central, só quando a pessoa toca, sem enviar dados dela (`lib/data/selic/selic_client.dart`, com `dart:io`), e a engine do **Shorebird** (`shorebird.yaml`) consulta `api.shorebird.dev` para verificar e baixar patches OTA, também sem enviar dados do usuário. Por isso, o manifest principal do Android tem a permissão `INTERNET`; o iOS não precisa de nada para HTTPS. Fora isso: sem Firebase, sem backend, sem web e sem outras chamadas de rede. Não adicione dependência que exija internet para coleta/rastreamento (analytics, anúncios, crash report remoto, fontes baixadas em tempo de execução).
- **Estado: signals v7** (D1). Pacote `signals` (`^7.1.0`), importado como `package:signals/signals_flutter.dart`.
  - Use `SignalBuilder(builder: (context) => ...)` — **proibido** `Watch(...)`, `.watch(context)`, `.unwatch()` e `SignalsMixin`.
  - Stores em `lib/features/<aba>/store/` mantêm signals privados (`signal(...)`) expostos apenas como `ReadonlySignal` (`.readonly()`), guardam `_isDisposed` antes de mutar após `await`, usam `computed(...)` para derivações, `batch()` em múltiplas escritas e encerram `StreamSubscription`/`EffectCleanup` no `dispose()`.
  - Injeção de dependência com `GetIt` em `lib/app/setup.dart`. **Proibido:** Riverpod, Provider, Bloc e `ChangeNotifier` para estado global.
- **Banco local: Drift (SQLite)** (D2), em `lib/data/db/`. Codegen (`build_runner`) é restrito ao Drift (não usar para `freezed`/`json_serializable`). Depois de mudar tabelas, rode `dart run build_runner build --force-jit` e versione o `*.g.dart` gerado.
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
- Atualize o `CHANGELOG.md` a cada entrega e registre mudanças de decisão em `docs/DECISOES.md`. O roadmap fica no quadro `carteiraeducada` no Trello: localize o card em `Priorizado`/`A Fazer` e mova para `"Para Revisar"` ao concluir (ou crie já em `"Para Revisar"` se não existia; nunca mova para `"Feito"`).

### Como criar uma nova regra

Nenhuma regra entra por antecipação. Toda regra automatizada só nasce quando **(a)** um erro real aconteceu e pode se repetir, ou **(b)** uma decisão arquitetural/produto precisa de proteção automática — e declara 4 campos: *Problema observado*, *O que garante*, *Custo* e *Condição de remoção*. Regra que gera mais exceções do que detecções é removida.

### Regras Vivas (`tool/check_boundaries.sh`)

| # | Regra | Problema observado | O que garante | Custo | Condição de remoção |
|---|---|---|---|---|---|
| **R1** | `lib/core/` e `lib/domain/` são Dart puro (sem Flutter, `material_ui`, Drift, Signals ou `features/`/`data/`) | Acoplamento de regra de negócio com UI/banco | Regras testáveis em Dart puro sem `WidgetTester` ou SQLite | grep no CI, ~0,1s | Invariante permanente do projeto |
| **R2** | `lib/design_system/` não importa `data/` ou `db/` | Acoplamento visual com persistência | Componentes reutilizáveis e independentes de banco | grep no CI | Deixar de existir `lib/design_system/` |
| **R3** | Contrato offline: sem pacotes de rede/telemetria em `lib/`, e `HttpClient` só em `lib/data/selic/` | Adição acidental de SDK com rede ou font downloader | Privacidade offline garantida (exceções: Selic e engine Shorebird) | grep no CI | Se o app deixar de ser offline-first |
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
