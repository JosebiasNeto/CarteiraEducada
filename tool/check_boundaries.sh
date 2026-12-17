#!/usr/bin/env bash
# Verifica as fronteiras arquiteturais e regras vivas do Carteira Educada.
# Fonte das regras: AGENTS.md (seção "Regras Vivas").
# Uso: ./tool/check_boundaries.sh   (exit 0 = OK, exit 1 = violação)
set -uo pipefail

cd "$(dirname "$0")/.." || exit 1

VIOLATIONS=0

fail() {
  echo "❌ $1"
  if [ -n "${2:-}" ]; then
    echo "$2" | head -20 | sed 's/^/    /'
  fi
  VIOLATIONS=$((VIOLATIONS + 1))
}

echo "→ Verificando fronteiras e invariantes (5 regras)..."

# R1. core/ e domain/ são Dart puro: sem Flutter, Drift, Signals, features/ ou data/.
if HITS=$(rg -n "package:(flutter|material_ui|cupertino_ui|drift|signals)/|(\.\./)+(features|data)/|package:carteira_educada/(features|data)/" lib/core/ lib/domain/ 2>/dev/null); then
  fail "[R1] lib/core/ e lib/domain/ devem ser Dart puro (sem UI, Drift, Signals ou features/data)" "$HITS"
fi

# R2. design_system/ não pode depender de data/ ou db/.
if HITS=$(rg -n "(\.\./)+data/|package:carteira_educada/data/" lib/design_system/ 2>/dev/null); then
  fail "[R2] lib/design_system/ não pode importar data/ ou db/" "$HITS"
fi

# R3. Privacidade e contrato de rede: proibido telemetria/analytics/crash/HTTP genérico/fontes remotas em lib/;
#     HttpClient só em selic/ (permitidos apenas Firebase oficial: firebase_core, firebase_auth, cloud_firestore, cloud_functions).
if HITS=$(rg -n "package:(http|dio|firebase_analytics|firebase_crashlytics|firebase_performance|firebase_messaging|sentry_flutter|google_fonts|datadog_flutter_plugin|rollbar_flutter|bugsnag_flutter)/" lib/ 2>/dev/null); then
  fail "[R3] proibido adicionar pacotes de telemetria/analytics/HTTP genérico/fontes remotas em lib/" "$HITS"
fi
if HITS=$(rg -n "\bHttpClient\b" lib/ --glob '!lib/data/selic/**' 2>/dev/null); then
  fail "[R3] uso direto de HttpClient só é permitido em lib/data/selic/" "$HITS"
fi

# R4. Toolchain atual: proibido package:flutter/material.dart e API legada Watch( do signals v6.
if HITS=$(rg -n "package:flutter/material\.dart" lib/ test/ 2>/dev/null); then
  fail "[R4] use package:material_ui/material_ui.dart no lugar de package:flutter/material.dart" "$HITS"
fi
if HITS=$(rg -n "\bWatch\s*\(" lib/ 2>/dev/null); then
  fail "[R4] use SignalBuilder no lugar de Watch() (signals v7)" "$HITS"
fi

# R5. Design System obrigatório: proibido cores hardcoded em lib/features/.
if HITS=$(rg -n "Colors\.(green|amber|red|orange)" lib/features/ 2>/dev/null); then
  fail "[R5] use context.appColors / AppPalette em vez de Colors.* hardcoded em lib/features/" "$HITS"
fi

if [ "$VIOLATIONS" -gt 0 ]; then
  echo ""
  echo "Falha: $VIOLATIONS violação(ões) encontrada(s)."
  exit 1
fi

echo "✅ Fronteiras OK (5 regras)"
