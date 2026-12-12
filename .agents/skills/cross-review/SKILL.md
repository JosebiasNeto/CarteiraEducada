---
name: cross-review
description: Executa revisão cruzada independente em contexto limpo comparando git diff e regras do Carteira Educada, gerando relatório padronizado com sinalização de risco.
---

# Skill: Revisão Cruzada Independente

## Postura do Revisor
Você está em uma sessão de auditoria independente. **Não assuma que o código está correto** e ignore qualquer resumo otimista anterior. Valide tudo diretamente no `git diff` e nos arquivos reais.

## Entradas Obrigatórias
1. `git diff` (staged + unstaged + novos arquivos da entrega).
2. `AGENTS.md`, `ROADMAP.md` e `.agents/skills/signals-audit/SKILL.md`.
3. Resultado real de `./tool/check_boundaries.sh`, `dart analyze --fatal-infos --fatal-warnings` e `flutter test`.

## O que Verificar
1. **Regras de negócio do Neto (`AGENTS.md`):** faturas separadas de despesas, dinheiro sempre em `int` centavos com `MoneyField`, sem dia/data de pagamento, Mês atual sem cartões, Investimentos sem receitas/despesas/faturas e sem "reserva de emergência", relatórios isolados, app offline.
2. **Auditoria Signals + Performance:** aplicar 100% do checklist de `.agents/skills/signals-audit/SKILL.md`.
3. **Bugs Lógicos e Banco (Drift):** migrações de esquema preservando dados existentes, race conditions após `await`, `unawaited_futures`, `use_build_context_synchronously`, cálculos em `lib/domain/rules/` cobertos por testes em `test/domain/`.
4. **Design System:** telas e sheets consomem `lib/design_system/` (`context.appColors`, `AppTypography`, `AppSpacing`, `AppCard`, etc.), funcionando em temas claro e escuro.
5. **Documentação:** `CHANGELOG.md` e `ROADMAP.md` (quando aplicável) refletem exatamente o que está no código.

## Formato Obrigatório de Saída

```markdown
# Revisão: <Nome / Resumo da Entrega>

## 1. Portões Automáticos
- `./tool/check_boundaries.sh`: PASSOU / FALHOU
- `dart analyze --fatal-infos --fatal-warnings`: PASSOU / FALHOU (detalhar)
- `flutter test`: PASSOU / FALHOU (X testes)
- Auditoria `signals-audit`: PASSOU / FALHOU
- `CHANGELOG.md` / `ROADMAP.md` atualizados: Sim / Não

## 2. Mapa de Mudanças por Camada
- **Domain (`lib/domain/`):** `caminho` — resumo em 1 linha
- **Data / DB (`lib/data/`):** `caminho` — resumo em 1 linha
- **Design System / Presentation (`lib/design_system/`, `lib/features/`):** `caminho` — resumo em 1 linha
- **App / Config / CI:** `caminho` — resumo em 1 linha

## 3. 🔴 Revisão Humana Obrigatória (Alto Risco — abrir no diff)
> Regras de cálculo (`lib/domain/rules/`), migrações Drift, backup/importação, stores (`effect()`/`dispose()`), chamadas de rede (`selic_client.dart`).
- [ ] `caminho/arquivo.dart:Lxx-Lyy` — Motivo objetivo para inspecionar.

## 4. 🟡 Pontos de Atenção e Trade-offs (Médio Risco)
- `caminho/arquivo.dart:Lxx` — Decisão tomada e trade-off envolvido.

## 5. 🟢 Baixo Risco (Validar rodando o app)
- `caminho/arquivo.dart` — breve descrição.

## 6. Achados da Revisão Cruzada
- **[Bloqueante / Corrigir antes do commit]** `arquivo:linha` — descrição objetiva.
- **[Corrigido]** (caso já validado em nova rodada)
- **[Decisão pendente]** (se houver ambiguidade)
```
