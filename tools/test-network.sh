#!/usr/bin/env bash
# Prueba de red completa en Linux: un servidor y 5 clientes headless (4 juegan, el quinto debe ser rechazado).
# Uso: tools/test-network.sh [modo] [ws]
#   modo: voodoo (por defecto), survival o greed
#   ws:   prueba el servidor online por WebSocket (ws://127.0.0.1:17780) en vez de ENet (UDP 17777)
set -u
GODOT="${GODOT:-godot}"
MODO="${1:-voodoo}"
TRANSPORTE="${2:-enet}"
cd "$(dirname "$0")/.."
LOGS=".godot-tmp"; mkdir -p "$LOGS"; rm -f "$LOGS/test-room-code.txt"
if [[ "$TRANSPORTE" == "ws" ]]; then
  SERVIDOR_ARGS=(--server --ws --bind 127.0.0.1 --port 17780 --no-http); DESTINO="ws://127.0.0.1:17780"
else
  SERVIDOR_ARGS=(--server --port 17777 --no-http); DESTINO=""
fi
"$GODOT" --headless --path . res://tests/server_fixture.tscn -- "${SERVIDOR_ARGS[@]}" >"$LOGS/server.log" 2>"$LOGS/server.err" &
PIDS=($!)
trap 'kill "${PIDS[@]}" 2>/dev/null' EXIT
sleep 1.5
for ROL in create guest1 guest2 guest3 extra; do
  "$GODOT" --headless --path . --script res://tests/test_network_match.gd -- "$ROL" "$MODO" $DESTINO >"$LOGS/$ROL.log" 2>"$LOGS/$ROL.err" &
  PIDS+=($!)
  if [[ "$ROL" == "create" ]]; then
    for _ in $(seq 30); do [[ -f "$LOGS/test-room-code.txt" ]] && break; sleep 0.1; done
  else sleep 0.2; fi
done
for PID in "${PIDS[@]:1}"; do wait "$PID"; done
FALLO=0; HASHES=()
for ROL in create guest1 guest2 guest3; do
  LINEA="$(grep 'MATCH PASS' "$LOGS/$ROL.log" || true)"
  if [[ -z "$LINEA" ]]; then echo "FALTA el resultado de $ROL"; FALLO=1; else echo "$LINEA"; HASHES+=("${LINEA##* }"); fi
  if grep -q 'SCRIPT ERROR' "$LOGS/$ROL.err"; then echo "Errores en $ROL:"; cat "$LOGS/$ROL.err"; FALLO=1; fi
done
grep -h "Fifth client" "$LOGS/extra.log" || { echo "El quinto cliente no fue rechazado"; FALLO=1; }
if [[ "$(printf '%s\n' "${HASHES[@]}" | sort -u | wc -l)" != "1" ]]; then echo "Los clientes no coinciden en el ranking"; FALLO=1; fi
if grep -q 'SCRIPT ERROR' "$LOGS/server.err"; then echo "Errores en el servidor:"; cat "$LOGS/server.err"; FALLO=1; fi
if [[ $FALLO == 0 ]]; then echo "OK: 4 clientes ($TRANSPORTE, $MODO) acaban la partida y coinciden; el quinto es rechazado."; fi
exit $FALLO
