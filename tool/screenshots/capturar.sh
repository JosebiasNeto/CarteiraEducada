#!/bin/bash
# Gera as capturas das lojas num simulador iOS. Uso: tool/screenshots/capturar.sh <UDID> <pasta-saida>
# Roda tool/screenshots/shots_main.dart (dados fictícios) e tira cada captura com simctl.
set -u
UDID="$1"; OUT="$2"
mkdir -p "$OUT" /tmp/ce_shots; rm -f /tmp/ce_shots/ready_* /tmp/ce_shots/ack_* /tmp/ce_shots/go /tmp/ce_shots/done
xcrun simctl boot "$UDID" 2>/dev/null; xcrun simctl bootstatus "$UDID" -b >/dev/null
xcrun simctl status_bar "$UDID" override --time 9:41 --batteryState charged --batteryLevel 100 --cellularMode active --cellularBars 4 --wifiBars 3
LOG=/tmp/ce_shots/run_$UDID.log
nohup flutter run -t tool/screenshots/shots_main.dart -d "$UDID" --pid-file /tmp/ce_shots/pid_$UDID > "$LOG" 2>&1 < /dev/null &
for i in $(seq 1 600); do grep -q "Dart VM Service\|Syncing files" "$LOG" && break; sleep 2; done
sleep 4; touch /tmp/ce_shots/go
for n in 01-inicio 02-mes 03-mes-base 04-investimentos 05-configuracoes 06-meta-cartao; do
  for i in $(seq 1 150); do [ -f /tmp/ce_shots/ready_$n ] && break; sleep 0.5; done
  xcrun simctl io "$UDID" screenshot --type=png "$OUT/$n.png"
  touch /tmp/ce_shots/ack_$n
done
kill "$(cat /tmp/ce_shots/pid_$UDID)" 2>/dev/null
xcrun simctl status_bar "$UDID" clear
echo CAPTURAS_OK
