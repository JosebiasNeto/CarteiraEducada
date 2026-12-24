#!/usr/bin/env bash
# Roda a suíte E2E local (web Playwright + app Flutter no simulador iOS) contra emuladores.
# Uso: ./scripts/e2e-local.sh [web|app]
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
MODE="all"
if [[ $# -gt 1 ]]; then
  echo "Uso: ./scripts/e2e-local.sh [web|app]" >&2
  exit 1
fi
if [[ $# -eq 1 ]]; then
  case "$1" in
    web|app) MODE="$1" ;;
    *)
      echo "Argumento inválido: $1. Use 'web', 'app' ou nenhum." >&2
      exit 1
      ;;
  esac
fi

JAVA21_HOME="${JAVA21_HOME:-/opt/homebrew/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home}"
if [[ -d "$JAVA21_HOME" ]]; then
  export JAVA_HOME="$JAVA21_HOME"
  export PATH="$JAVA_HOME/bin:$PATH"
fi

if ! command -v flutter >/dev/null 2>&1 && [[ -d "$HOME/src/flutter/bin" ]]; then
  export PATH="$HOME/src/flutter/bin:$PATH"
fi

if ! command -v firebase >/dev/null 2>&1; then
  echo "Erro: firebase CLI não encontrado no PATH." >&2
  exit 1
fi

for porta in 9099 8080 5101 8787 8788; do
  if nc -z 127.0.0.1 "$porta" >/dev/null 2>&1; then
    echo "Erro: 127.0.0.1:${porta} já está em uso. Encerre o processo antes de rodar." >&2
    exit 1
  fi
done

PROJECT="carteiraeducada"
export GCLOUD_PROJECT="$PROJECT"
export FIRESTORE_EMULATOR_HOST="127.0.0.1:8080"
export FIREBASE_AUTH_EMULATOR_HOST="127.0.0.1:9099"
export MCP_PUBLIC_BASE_URL="http://127.0.0.1:8787"
export BASE_URL="$MCP_PUBLIC_BASE_URL"
export E2E_STRIPE_URL="http://127.0.0.1:8788"
export QUALIDADE_PROJETO="${QUALIDADE_PROJETO:-carteiraeducada}"

# Pasta temporária própria: sem ela, outro emulador ao fechar pode apagar os arquivos deste.
export TMPDIR="/tmp/e2e-carteiraeducada"
mkdir -p "$TMPDIR"

EMU_LOG="$(mktemp "${TMPDIR:-/tmp}/ce-emu.log.XXXXXX")"
SRV_LOG="$(mktemp "${TMPDIR:-/tmp}/ce-srv.log.XXXXXX")"
WEB_LOG="$(mktemp "${TMPDIR:-/tmp}/ce-web.log.XXXXXX")"
APP_LOG="$(mktemp "${TMPDIR:-/tmp}/ce-app.log.XXXXXX")"
EVID_LOG="$(mktemp "${TMPDIR:-/tmp}/ce-evid.log.XXXXXX")"
EMU_PID=""
SRV_PID=""
EVID_PID=""

parar_processo() {
  local pid="$1"
  if [[ -n "$pid" ]] && kill -0 "$pid" 2>/dev/null; then
    pkill -TERM -P "$pid" 2>/dev/null || true
    kill -TERM "$pid" 2>/dev/null || true
    wait "$pid" 2>/dev/null || true
  fi
}

cleanup() {
  if [[ -n "$EVID_PID" ]]; then
    curl -fsS -m 5 "http://127.0.0.1:8799/encerrar" >/dev/null 2>&1 || true
    parar_processo "$EVID_PID"
    EVID_PID=""
  fi
  parar_processo "$SRV_PID"
  SRV_PID=""
  if [[ -n "$EMU_PID" ]] && kill -0 "$EMU_PID" 2>/dev/null; then
    pkill -TERM -P "$EMU_PID" 2>/dev/null || kill -TERM "$EMU_PID" 2>/dev/null || true
    wait "$EMU_PID" 2>/dev/null || true
    for _ in $(seq 1 20); do
      if ! nc -z 127.0.0.1 8080 >/dev/null 2>&1 && ! nc -z 127.0.0.1 5101 >/dev/null 2>&1; then
        break
      fi
      sleep 1
    done
    EMU_PID=""
  fi
  rm -f "$EMU_LOG" "$SRV_LOG" "$WEB_LOG" "$APP_LOG" "$EVID_LOG"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

echo "Compilando mcp-server..."
(cd "$ROOT/mcp-server" && npm run build)

# Pasta isolada das functions com .env fictício (nunca lê .env* nem .secret* reais).
FUNCOES="$ROOT/.worktrees/e2e/functions"
rm -rf "$FUNCOES"
mkdir -p "$FUNCOES"
for item in "$ROOT/mcp-server"/* "$ROOT/mcp-server"/.*; do
  [[ -e "$item" || -L "$item" ]] || continue
  nome="$(basename "$item")"
  case "$nome" in
    .|..|.env*|.secret*|e2e) continue ;;
  esac
  ln -s "$item" "$FUNCOES/$nome"
done
cat <<'EOF' >"$FUNCOES/.env"
MCP_PUBLIC_BASE_URL=http://127.0.0.1:8787
EOF

echo "Subindo emuladores Firebase (auth 9099, firestore 8080, functions 5101)..."
firebase emulators:start \
  --config "$ROOT/firebase.e2e.json" \
  --project "$PROJECT" \
  --only auth,firestore,functions \
  >"$EMU_LOG" 2>&1 &
EMU_PID=$!

READY=0
for _ in $(seq 1 120); do
  if grep -q "All emulators ready" "$EMU_LOG" 2>/dev/null; then
    READY=1
    break
  fi
  if ! kill -0 "$EMU_PID" 2>/dev/null; then
    echo "Erro: emulador encerrou antes de ficar pronto. Log:" >&2
    cat "$EMU_LOG" >&2
    exit 1
  fi
  sleep 1
done
if [[ "$READY" -ne 1 ]]; then
  echo "Erro: emulador não ficou pronto em 120 s. Log:" >&2
  cat "$EMU_LOG" >&2
  exit 1
fi

echo "Subindo servidor MCP + Stripe fictício (8787/8788)..."
"$ROOT/mcp-server/node_modules/.bin/tsx" "$ROOT/mcp-server/e2e/servidor.ts" >"$SRV_LOG" 2>&1 &
SRV_PID=$!

SRV_READY=0
for _ in $(seq 1 60); do
  if curl -fsS "http://127.0.0.1:8787/health" >/dev/null 2>&1; then
    SRV_READY=1
    break
  fi
  if ! kill -0 "$SRV_PID" 2>/dev/null; then
    echo "Erro: servidor E2E encerrou antes de responder. Log:" >&2
    cat "$SRV_LOG" >&2
    exit 1
  fi
  sleep 1
done
if [[ "$SRV_READY" -ne 1 ]]; then
  echo "Erro: servidor E2E não respondeu em 60 s. Log:" >&2
  cat "$SRV_LOG" >&2
  exit 1
fi

FAILED=0

rodar_web() {
  echo "==> Rodando testes web (Playwright)..."
  if [[ ! -e "$ROOT/e2e/node_modules" ]]; then
    if [[ -d "$ROOT/../tarecco/e2e/node_modules" ]]; then
      ln -s "$ROOT/../tarecco/e2e/node_modules" "$ROOT/e2e/node_modules"
    else
      echo "Erro: e2e/node_modules não existe e ../tarecco/e2e/node_modules não foi encontrado." >&2
      return 1
    fi
  fi

  export PW_CHANNEL="${PW_CHANNEL:-chrome}"
  export E2E_LENTO="${E2E_LENTO:-1}"

  local ffmpeg_bin
  ffmpeg_bin="$(command -v ffmpeg || true)"
  if [[ -n "$ffmpeg_bin" && -z "${PLAYWRIGHT_BROWSERS_PATH:-}" ]]; then
    local ffmpeg_rev
    ffmpeg_rev="$(node -e "const b = require(process.argv[1]).browsers.find((x) => x.name === 'ffmpeg'); process.stdout.write(String(b?.revision ?? ''));" "$ROOT/e2e/node_modules/playwright-core/browsers.json")"
    if [[ -n "$ffmpeg_rev" ]]; then
      export PLAYWRIGHT_BROWSERS_PATH="$ROOT/.worktrees/e2e/playwright"
      local ffmpeg_dir="$PLAYWRIGHT_BROWSERS_PATH/ffmpeg-$ffmpeg_rev"
      mkdir -p "$ffmpeg_dir"
      ln -sf "$ffmpeg_bin" "$ffmpeg_dir/ffmpeg-mac"
      : > "$ffmpeg_dir/INSTALLATION_COMPLETE"
    fi
  fi
  if [[ -n "$ffmpeg_bin" ]]; then
    export PW_VIDEO="${PW_VIDEO:-on}"
  else
    export PW_VIDEO="${PW_VIDEO:-off}"
  fi

  : >"$WEB_LOG"
  set +e
  (cd "$ROOT/e2e" && npx playwright test) 2>&1 | tee "$WEB_LOG"
  local rc=${PIPESTATUS[0]}
  set -e

  read -r passou falhou pulou < <(python3 - "$WEB_LOG" "$rc" <<'PY'
import re, sys
texto = open(sys.argv[1], errors="replace").read()
rc = int(sys.argv[2])
limpo = re.sub(r"\x1b\[[0-9;?]*[ -/]*[@-~]", "", texto)
p = sum(int(x) for x in re.findall(r"^\s*(\d+)\s+passed\b", limpo, re.M))
f = sum(int(x) for x in re.findall(r"^\s*(\d+)\s+(?:failed|timed out)\b", limpo, re.M))
s = sum(int(x) for x in re.findall(r"^\s*(\d+)\s+skipped\b", limpo, re.M))
if rc != 0 and f == 0:
    f = 1
print(p, f, s)
PY
  )
  echo "RESULTADO web passou=${passou} falhou=${falhou} pulou=${pulou}"
  if [[ "$rc" -ne 0 || "$falhou" -gt 0 ]]; then
    FAILED=1
  fi
}

rodar_app() {
  echo "==> Preparando simulador e cópia do app..."
  local device="${DEVICE:-}"
  if [[ -z "$device" ]]; then
    local sim_name="qa-e2e-iphone"
    local sim_line
    sim_line="$(xcrun simctl list devices available | grep -E "^[[:space:]]+${sim_name} \([0-9A-Fa-f-]+\)" | head -1 || true)"
    if [[ -z "$sim_line" ]]; then
      device="$(xcrun simctl create "$sim_name" "iPhone 17")"
    else
      device="$(printf '%s\n' "$sim_line" | sed -E 's/.*\(([0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12})\).*/\1/')"
    fi
    # Reinicia o simulador: um alerta deixado por outro app ficaria por cima das telas.
    xcrun simctl shutdown "$device" 2>/dev/null || true
    xcrun simctl boot "$device" 2>/dev/null || true
    xcrun simctl bootstatus "$device" -b
  fi

  local app_dir="$ROOT/.worktrees/e2e/app"
  mkdir -p "$app_dir"
  rsync -a --delete "$ROOT/lib/" "$app_dir/lib/"
  rsync -a --delete "$ROOT/assets/" "$app_dir/assets/"
  rsync -a --delete "$ROOT/integration_test/" "$app_dir/integration_test/"
  rsync -a --delete --exclude='/Pods/' "$ROOT/ios/" "$app_dir/ios/"
  cp -p "$ROOT/pubspec.yaml" "$ROOT/pubspec.lock" "$ROOT/analysis_options.yaml" "$ROOT/shorebird.yaml" "$app_dir/"

  local evid_args=()
  local evid_script="$ROOT/../scripts/evidencias_ios.py"
  if [[ -n "${QUALIDADE_PASTA:-}" && -f "$evid_script" ]]; then
    local commit
    commit="$(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null || true)"
    echo "Subindo servidor de evidências iOS na porta 8799..."
    python3 "$evid_script" \
      --udid "$device" \
      --porta 8799 \
      --pasta "$QUALIDADE_PASTA" \
      --projeto "$QUALIDADE_PROJETO" \
      --commit "$commit" \
      >"$EVID_LOG" 2>&1 &
    EVID_PID=$!
    for _ in $(seq 1 30); do
      if curl -fsS "http://127.0.0.1:8799/saude" >/dev/null 2>&1; then
        break
      fi
      sleep 0.5
    done
    evid_args=(--dart-define=EVIDENCIAS=http://127.0.0.1:8799)
  fi

  echo "==> Rodando testes do app (Flutter integration_test)..."
  : >"$APP_LOG"
  set +e
  (
    cd "$app_dir"
    flutter pub get && \
    TMPDIR="$(getconf DARWIN_USER_TEMP_DIR)" flutter test integration_test/app_e2e_test.dart \
      -d "$device" \
      --reporter expanded \
      --dart-define=USE_FIREBASE_EMULATOR=true \
      --dart-define=EMULATOR_HOST=127.0.0.1 \
      --dart-define=EMULATOR_FUNCTIONS_PORT=5101 \
      --dart-define=E2E=true \
      ${evid_args[@]+"${evid_args[@]}"}
  ) 2>&1 | tee "$APP_LOG"
  local rc=${PIPESTATUS[0]}
  set -e

  if [[ -n "$EVID_PID" ]]; then
    curl -fsS -m 10 "http://127.0.0.1:8799/encerrar" >/dev/null 2>&1 || true
    parar_processo "$EVID_PID"
    EVID_PID=""
  fi

  read -r passou falhou pulou < <(python3 - "$APP_LOG" "$rc" <<'PY'
import re, sys
texto = open(sys.argv[1], errors="replace").read()
rc = int(sys.argv[2])
limpo = re.sub(r"\x1b\[[0-9;?]*[ -/]*[@-~]", "", texto).replace("\r", "\n")
linhas = re.findall(r"^\s*\d+:\d{2}\s+\+(\d+)(?:\s+~(\d+))?(?:\s+-(\d+))?:", limpo, re.M)
p, s, f = (int(linhas[-1][0]), int(linhas[-1][1] or 0), int(linhas[-1][2] or 0)) if linhas else (0, 0, 0)
if rc != 0 and (p + f + s) == 0:
    f = 1
print(p, f, s)
PY
  )
  echo "RESULTADO app passou=${passou} falhou=${falhou} pulou=${pulou}"
  if [[ "$rc" -ne 0 || "$falhou" -gt 0 ]]; then
    FAILED=1
  fi
}

if [[ "$MODE" == "all" || "$MODE" == "web" ]]; then
  rodar_web
fi
if [[ "$MODE" == "all" || "$MODE" == "app" ]]; then
  rodar_app
fi

exit "$FAILED"
