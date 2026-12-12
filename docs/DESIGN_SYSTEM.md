# Design System & Estudo de Caso — Carteira Educada

Este documento registra o estudo de caso do redesign completo do **Carteira Educada** e a arquitetura do Design System em `lib/design_system/`, derivada diretamente da identidade visual oficial da marca.

---

## 1. Estudo de caso: diagnóstico e direção visual

### O que havia antes
- Material 3 padrão gerado apenas com `colorSchemeSeed` verde esmeralda, desconectado da identidade real da marca.
- Cores semânticas hardcoded (`Colors.green.shade700`, `Colors.amber.shade700`) que perdiam contraste em modo escuro.
- Tipografia padrão do sistema sem `tabularFigures`, desalinhando colunas de valores em reais (`R$`).
- Espaçamentos inconsistentes (`8`, `12`, `16`), seções recolhíveis soltas no fundo da tela e formulários com campos e botões colados.
- Ausência da marca (logo e tom editorial) no Onboarding e no cabeçalho do app.

### A nova direção visual (identidade da logo oficial)
A marca **Carteira Educada** combina um ícone minimalista de **livro + carteira** em traços arredondados com uma composição de **alto contraste editorial**:
- **Dourado Carteira (`#F7BB32` / `#FFBA1C`):** energia, patrimônio, metas e destaque em ações principais e gráficos de projeção.
- **Obsidiana (`#0D1319`):** preto azulado profundo usado nos traços da marca e nos **Hero Cards** (Metas dos cartões no Início, Modelo Mensal no Mês base e Patrimônio acumulado em Investimentos).
- **Canvas Off-White (`#F6F5F0`) e Superfícies Brancas (`#FFFFFF`):** leitura limpa, quente e organizada para as listas do dia a dia no tema claro, com equivalentes escuros em `#0B1015` e `#131B23`.
- **Tipografia offline:** `Plus Jakarta Sans` (pesos 400, 500, 600 e 700 em `assets/fonts/`, licença SIL OFL), sempre com `FontFeature.tabularFigures()` em valores monetários e percentuais.

---

## 2. Tokens (`lib/design_system/tokens/`)

### Cores (`app_colors.dart`)
| Token | Claro | Escuro | Uso |
|---|---|---|---|
| `brandGold` | `#F7BB32` | `#F7BB32` | Acentos, barras de projeção, ícone da marca |
| `brandGoldText` | `#9A6500` | `#F7BB32` | Textos/ícones dourados com contraste acessível |
| `brandGoldSoft` | `#FFF5DC` | `#2B220B` | Badges, indicador da barra inferior, destaques suaves |
| `canvas` | `#F6F5F0` | `#0B1015` | Fundo das telas (`Scaffold`) |
| `card` | `#FFFFFF` | `#131B23` | Cards e sheets |
| `subtle` | `#EFEDE6` | `#1B2530` | Inputs preenchidos e caixas secundárias |
| `border` | `#E5E1D6` | `#253240` | Bordas 1px e divisores |
| `heroSurface` | `#0D1319` | `#151E28` | Hero cards com gradiente para `#1D2834` |
| `positive` | `#0F7B55` | `#34D399` | Receitas, itens executados e saldos positivos |
| `warning` | `#B46900` | `#F7BB32` | Alertas (meta >= 80%, lembretes e avisos) |
| `negative` | `#C62839` | `#F87171` | Prejuízos, alertas acima da meta e saldos negativos |

Acesso nos widgets via `context.appColors` (`ThemeExtension<AppColors>`).

### Tipografia, espaçamentos e raios
- **`AppTypography` (`app_typography.dart`):** `PlusJakartaSans` + estilos numéricos `moneyHero`, `moneyLarge`, `moneyMedium`, `moneyRegular` (com `tabularFigures`) e `eyebrow` (caixa alta com `letterSpacing: 1.3`).
- **`AppSpacing` (`app_spacing.dart`):** escala `xxs (2)`, `xs (4)`, `sm (8)`, `md (12)`, `lg (16)`, `xl (20)`, `xxl (24)`, `xxxl (32)`.
- **`AppRadii` (`app_radii.dart`):** `xs (8)`, `sm (10)`, `md (14)`, `lg (18)`, `xl (24)`, `pill (999)`.

---

## 3. Catálogo de componentes (`lib/design_system/components/`)

Importe tudo pelo barrel único `package:carteira_educada/design_system/design_system.dart`:

- `AppBrandMark` e `AppBrandLockup`: logo vetorial em `CustomPainter` e medalhão completo da marca.
- `AppCard`: container padrão com variantes `standard`, `hero`, `subtle` e `warning`.
- `AppBadge` e `AppIconBadge`: pílulas de status e ícones em contêiner suave.
- `ValueRow`: linha rótulo + valor tabular.
- `TotalCard`: cartão não expansível de totais com ícone e cor semântica.
- `CollapsibleSection`: seção expansível dentro de `AppCard` com total tabular no cabeçalho.
- `TotalsStrip`: Hero Card escuro do Mês base (`Receitas`, `Cartões`, `Despesas` e `Sobra para investir`).
- `MonthHeader`: seletor mensal em pílula com suporte a swipe horizontal e atalho `Hoje` centralizado.
- `SectionHeader` e `AddTile`: cabeçalho editorial em caixa alta e linha de adição com ícone dourado.
- `showFormSheet` e `AppSheetNotice`: bottom sheets com safe area, espaçamento padrão e banners auxiliares.
