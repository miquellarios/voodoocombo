#!/usr/bin/env bash
# Fase 17: un servidor y dos clientes reales que se lanzan habilidades por la red (calavera, fosa, llave y minas).
# Uso: tools/test-skills-network.sh [ws]
set -u
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/.."
LOGS=".godot-tmp"; mkdir -p "$LOGS"; rm -f "$LOGS/test-skills-code.txt"
if [[ "${1:-enet}" == "ws" ]]; then
  SERVIDOR_ARGS=(--server --ws --bind 127.0.0.1 --port 17780 --no-http); DESTINO="ws://127.0.0.1:17780"
else
  SERVIDOR_ARGS=(--server --port 17777 --no-http); DESTINO=""
fi
"$GODOT" --headless --path . res://tests/server_fixture.tscn -- "${SERVIDOR_ARGS[@]}" --jitter >"$LOGS/skills-server.log" 2>&1 &
PIDS=($!)
trap 'kill "${PIDS[@]}" 2>/dev/null' EXIT
sleep 1.5
for ROL in A B; do
  "$GODOT" --headless --path . --script res://tests/fase17/net_skills.gd -- "$ROL" $DESTINO >"$LOGS/skills-$ROL.log" 2>&1 &
  PIDS+=($!)
  sleep 0.5
done
FALLO=0
for PID in "${PIDS[@]:1}"; do wait "$PID" || FALLO=1; done
grep -h "NETSKILLS\|ERROR" "$LOGS"/skills-A.log "$LOGS"/skills-B.log
exit $FALLO
