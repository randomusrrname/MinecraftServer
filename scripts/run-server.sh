#!/usr/bin/env bash
#
# Arranca Paper con los flags de Aikar y, si STOP_AFTER_SECONDS > 0,
# avisa en el chat y manda "stop" antes de que termine el job de Actions.
#
# Uso local:
#   SERVER_MEMORY=4G ./scripts/run-server.sh
#   STOP_AFTER_SECONDS=3600 ./scripts/run-server.sh
#
set -euo pipefail

cd "$(dirname "$0")/../server"

MEMORY="${SERVER_MEMORY:-5G}"
STOP_AFTER_SECONDS="${STOP_AFTER_SECONDS:-0}"
JAVA_BIN="${JAVA_BIN:-java}"

[ -f paper.jar ] || { echo "error: falta server/paper.jar" >&2; exit 1; }

STOP_PID=""
READY_PID=""
cleanup() {
  if [ -n "$STOP_PID" ]; then
    kill "$STOP_PID" 2>/dev/null || true
  fi
  if [ -n "$READY_PID" ]; then
    kill "$READY_PID" 2>/dev/null || true
  fi
  rm -f input
}
trap cleanup EXIT

rm -f input console.log
mkfifo input
exec 3<>input

if [ "$STOP_AFTER_SECONDS" -gt 0 ] 2>/dev/null; then
  (
    sleep "$STOP_AFTER_SECONDS"
    echo "say El servidor se reinicia en 1 minuto. Guardá tu progreso." >&3 || true
    sleep 60
    echo "stop" >&3 || true
  ) &
  STOP_PID=$!
fi

# Avisa en el log de Actions cuando Paper terminó de arrancar.
(
  for _ in $(seq 1 150); do
    if grep -q 'Done (' console.log 2>/dev/null; then
      echo "Servidor listo: Done."
      exit 0
    fi
    sleep 2
  done
) &
READY_PID=$!

set +e
"$JAVA_BIN" \
  -Xms"$MEMORY" -Xmx"$MEMORY" \
  -XX:+UseG1GC \
  -XX:+ParallelRefProcEnabled \
  -XX:MaxGCPauseMillis=200 \
  -XX:+UnlockExperimentalVMOptions \
  -XX:+DisableExplicitGC \
  -XX:+AlwaysPreTouch \
  -XX:G1NewSizePercent=30 \
  -XX:G1MaxNewSizePercent=40 \
  -XX:G1HeapRegionSize=8M \
  -XX:G1ReservePercent=20 \
  -XX:G1HeapWastePercent=5 \
  -XX:G1MixedGCCountTarget=4 \
  -XX:InitiatingHeapOccupancyPercent=15 \
  -XX:G1MixedGCLiveThresholdPercent=90 \
  -XX:G1RSetUpdatingPauseTimePercent=5 \
  -XX:SurvivorRatio=32 \
  -XX:+PerfDisableSharedMem \
  -XX:MaxTenuringThreshold=1 \
  -Dusing.aikars.flags=https://mcflags.emc.gs \
  -Daikars.new.flags=true \
  -jar paper.jar nogui <&3 > console.log 2>&1
status=$?
set -e

echo "----- últimas líneas de server/console.log -----"
tail -n 120 console.log || true
exit "$status"
