---
name: signals-audit
description: Audita código Flutter usando signals v7, GetIt e boas práticas de performance no Carteira Educada para detectar vazamentos de memória, APIs depreciadas, mutações diretas e violações de fronteira.
---

# Skill: Auditoria de Signals v7, GetIt e Performance

> **Contexto:** O `deprecated_member_use` do pacote `signals` v7 bloqueia `Watch(...)`, `.watch(context)`, `.unwatch()` e `SignalsMixin`, e `tool/check_boundaries.sh` verifica `Watch(` em `lib/`. Este checklist cobre as regras que o compilador não verifica sozinho.

Execute este checklist item a item sobre os arquivos alterados (ou `git diff`):

## 1. API Moderna `signals` v7
- [ ] Nenhum uso de `Watch(...)`, `.watch(context)`, `.unwatch()` ou `SignalsMixin`.
- [ ] Apenas `SignalBuilder(builder: (context) => ...)`, `SignalWidget` ou `SignalStatefulWidget`.
- [ ] Nenhum signal lido apenas dentro de callback assíncrono esperando disparar rebuild de UI.

## 2. Encapsulamento e Modelagem de Estado
- [ ] Zero signals globais soltos fora de stores em `lib/features/*/store/`.
- [ ] Todos os signals expostos por stores são `ReadonlySignal` (via `.readonly()` criado no campo, nunca no getter).
- [ ] Nenhuma UI ou outro código externo atribuindo `.value =` diretamente em signal de store.
- [ ] Nenhuma mutação in-place (`list.value.add(...)`, `map.value[k] = v`) em `Signal`.

## 3. Ciclo de Vida, `GetIt` e Memória
- [ ] Nenhum `signal()`, `computed()` ou `effect()` instanciado dentro de `build()`.
- [ ] Todo `effect()` captura `EffectCleanup` e chama no `dispose()`.
- [ ] Toda store mantém `_isDisposed`, verifica `if (_isDisposed) return;` após `await` antes de mutar signals e encerra todas as `StreamSubscription` do Drift no `dispose()` (usando `unawaited(s.cancel())`).
- [ ] `TextEditingController`, `ScrollController`, `Timer` e `StreamSubscription` sempre encerrados no `dispose()`.

## 4. Reatividade e Performance
- [ ] `computed()` usado para valores derivados; `effect()` restrito a efeitos colaterais (snackbar, IO, navegação).
- [ ] `batch()` usado sempre que 2+ signals são atualizados na mesma ação.
- [ ] Leituras dentro de `effect()` que não devem gerar ciclo infinito usam `.peek()` ou `untracked()`.
- [ ] Escopo de rebuild mínimo: `SignalBuilder` envolvendo só o trecho que muda.
- [ ] Evitar métodos privados `_buildX()` retornando widgets — preferir `StatelessWidget` com `const`.

## 5. Fronteiras e Design System
- [ ] `lib/core/` e `lib/domain/` livres de Flutter, `material_ui`, Drift e Signals.
- [ ] Nenhum `package:flutter/material.dart` (usar `package:material_ui/material_ui.dart`).
- [ ] Nenhuma cor hardcoded (`Colors.green`, `Colors.amber`, `Colors.red`) em `lib/features/` — usar `context.appColors` / `AppPalette`.
