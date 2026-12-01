# Fase 15f: reconexión automática

> **Para Codex.** Es lo único que falta de la fase 15. El resto (15a-15e y 15g) lo hizo Claude el 01/12/2026.
>
> **Antes de empezar:**
> 1. Haz `git pull`. Claude cambió mucho código; no trabajes sobre una copia vieja.
> 2. Lee el apartado **"Registro de Claude"** al final de `docs/BITACORA.md`.
> 3. `AGENTS.md` de la raíz ya es el de la fase 15. **No lo sustituyas.**
> 4. **Solo tocas lo que pide este documento.** Mientras tanto, Claude monta el servidor de Oracle y no toca el código de red.
>
> ⚠️ **El servidor de Oracle se actualiza solo desde `main` cada 10 minutos.** No hagas `push` de nada que no pase:
> - `godot --headless --path . --script res://tests/run_tests.gd`
> - `tools/test-network.sh voodoo ws`
> - `tools/test-network.sh voodoo` (ENet)
> - `tools/test-reconnect.sh` (el test nuevo de este documento)
>
> Si no puedes ejecutar `.sh` en Windows, lanza los mismos procesos a mano o con un `.ps1` equivalente (como `tools/test-network.ps1`).

## El objetivo

Si a alguien se le corta el wifi un momento, o se le bloquea el móvil o el portátil, **no pierde la partida**.
- El servidor le guarda el hueco **20 s**.
- El juego reintenta solo y lo vuelve a meter **en la misma sala, con el mismo muñeco y la misma puntuación**.
- La partida de los demás **no se para**.

Hoy, si se corta la conexión:
- el cliente vuelve al menú;
- el servidor hace "puff" con su muñeco (`MatchSim.disconnect_player`) al momento.

## Cómo está el código ahora (para orientarte)

**Servidor** (`net/server_main.gd`):
- `Net.peer_left` → `_depart(peer)` → `directory.leave(peer)` lo quita de `room.players`. Si la partida está en marcha, además `room.sim.disconnect_player(peer)`.
- Las entradas van por `peer_id` en `room.inputs`, `room.sequences`, `room.applied_sequences`, `room.input_queue` y `room.action_sequences`.
- La votación (`core/arena_vote.gd`) guarda `votes[peer_id]` y la lista de votantes.

**Simulación** (`core/match_sim.gd`):
- Cada jugador tiene `peer_id`. El resto (golpes, robos, premios) va por índice, así que **cambiar `peer_id` no rompe nada**.

**Cliente:**
- `Net.disconnected("server_lost")` → `main._network_lost()` vuelve al menú si había partida.
- Fuera de partida, `OnlineLobby._error("server_lost")` vuelve a la pantalla JUGAR.
- `ClientMatch.setup(initial, peer_id)` busca su jugador por `peer_id`.
- La URL del servidor sale de `OnlineConfig.ws_url()`.

**Snapshots:** `net/snapshot_codec.gd` compacta los jugadores (`pv`). Un campo nuevo que se tenga que dibujar hay que añadirlo ahí.

## 15f-1 · Servidor: token y hueco guardado

**Token:**
- Al entrar en una sala (`create`, `join` o `quick`), el servidor genera un `token` aleatorio de 16 caracteres hexadecimales (`Crypto.new().generate_random_bytes(8).hex_encode()`).
- Guárdalo en `room["tokens"][token] = peer_id`. **Nunca dentro de `room.players`**: `public_state()` manda `players` a todos, y los demás no pueden ver tu token.
- Se lo mandas **solo a ese jugador**, dentro del estado de `room_joined`, como `state["token"]`.

**Al caerse un jugador** (`_depart` por `peer_left`, **no** por `leave` voluntario):
- Si la sala está en `lobby`, `voting`, `loading` o `playing` y el jugador tiene token, **no lo quites**. Márcalo:
  - `player["away"] = true` y `player["away_since"] = directory.clock`.
  - En la simulación, el muñeco se queda quieto. Las entradas ya caducan solas con `NET_INPUT_TIMEOUT`: comprueba que se para y no sigue andando.
  - `membership.erase(peer_viejo)`.
- `_publish(room)` para que los demás lo vean.

**Si `leave` es voluntario** (botón SALIR): como ahora, sin hueco.

**Pasados `GameConfig.RECONNECT_GRACE_SECONDS = 20.0`:**
- Haz lo de ahora: `directory.leave` + `sim.disconnect_player` ("puff"), y borra su token.
- Revísalo en `_process`, una vez por segundo como mucho.

**Mientras alguien está "away":**
- En `lobby`, `LobbyRules.all_ready` no tiene que esperar por él. Cuenta como no listo, y si todos los demás están listos, se espera a que vuelva o a que pasen los 20 s.
- En `voting`, su voto no hace falta para acabar antes de tiempo.

## 15f-2 · Servidor: `rejoin`

**Nuevo RPC en `autoload/net.gd`:**
```gdscript
@rpc("any_peer", "call_remote", "reliable")
func rejoin_room(code: String, token: String, version: String) -> void:
	_receive("rejoin", {"code": code, "token": token, "version": version})
```
Añade `"rejoin"` a `RpcRules.valid()`: los tres campos tienen que ser `String`.

**En el servidor, `rejoin`:**
1. Busca la sala por `code` y el token en `room.tokens`.
   - Si no está, o ya pasaron los 20 s → `room_error("rejoin_expired")`.
   - El cliente enseña "No se ha podido volver a la partida" y vuelve a JUGAR.
2. Cambia el `peer_id` viejo por el nuevo (`sender`) en todos estos sitios:
   - `room.players[i].peer_id`, y quita `away` y `away_since`;
   - `room.host`, si era él;
   - `room.sim.players[j].peer_id`, si hay partida;
   - `room.vote.votes` y la lista de votantes, si hay votación;
   - `room.tokens[token] = sender`;
   - `membership[sender] = code`.
   - En `room.inputs`, `room.sequences`, `room.applied_sequences`, `room.input_queue` y `room.action_sequences`, **borra las claves del peer viejo**. El cliente nuevo empieza su `seq` desde 0.
3. Responde `room_joined(code, state)` con `state["token"] = token` y `state["rejoined"] = true`.
   - Si la sala está en `loading` o `playing`, añade también `state["initial"] = room.sim.snapshot()`, para que el cliente monte su `ClientMatch`.
4. `_publish(room)` y apúntalo en el log: `room rejoin CODE peer`.

## 15f-3 · Cliente: reintentar solo

**Dónde guardar lo necesario:** en el autoload `Net`.
```gdscript
var reconnect := {}   # {"url", "code", "token", "saved_at"}
```
- Se rellena al recibir `room_joined` con token, si la conexión es WebSocket.
- Se guarda también en `user://reconexion.json`, con `saved_at = Time.get_unix_time_from_system()`.
- Se borra al salir de la sala a propósito (SALIR, MENÚ del podio) y cuando el servidor contesta `rejoin_expired`.

**Al caerse la conexión** (`server_lost`) con `reconnect` lleno:
- **No vuelvas al menú.** Enseña un cartel centrado sobre lo que haya (lobby o partida): "Reconectando… (N)", donde N son los segundos que quedan de los 20.
  - Fondo oscuro translúcido; texto en hueso con N en brasa.
- Cada `GameConfig.RECONNECT_RETRY_SECONDS = 2.0`: `Net.join_server(reconnect.url)`. Al conectar, `Net.rejoin_room.rpc_id(1, code, token, GameConfig.NET_VERSION)`.
- Si pasan los 20 s: el cartel dice "Se ha perdido la conexión" 2 s y vuelves a JUGAR, como ahora.

**Al volver** (`room_joined` con `rejoined`):
- Si estabas en el lobby o la votación, sigues ahí.
- Si estabas en partida: `client_match = ClientMatch.setup(state.initial, nuevo_peer_id)`, sin pantalla de carga ni cuenta atrás. Sigues jugando con el mismo muñeco y la misma puntuación.

**En la web, si recargas la página:**
- Al arrancar, si `user://reconexion.json` tiene menos de 20 s, vas directo a "Reconectando…" y pruebas el `rejoin`.
- Va antes que el enlace `?sala=`: si hay los dos, manda la reconexión.

**Los demás jugadores:**
- **Encima del muñeco** del que se ha caído, "Reconectando…" en gris pequeño, en lugar de su nombre. Hace falta llevar `away` en el snapshot: añádelo a los campos compactos de `snapshot_codec.gd`.
- **En el lobby**, en su placa, "Reconectando…" en vez de LISTO o "…".

**Textos (I18n, es/ca/en):**
- `reconnecting` = "Reconectando… (%d)"
- `reconnect_failed` = "Se ha perdido la conexión"
- `reconnect_other` = "Reconectando…"
- `room_rejoin_expired` = "No se ha podido volver a la partida"

## 15f-4 · Pruebas

**`tests/test_reconnect.gd` + `tools/test-reconnect.sh`**, con el servidor de pruebas (`tests/server_fixture.tscn -- --server --ws --bind 127.0.0.1 --port 17781 --no-http`). Usa una partida más larga (por ejemplo, `--reconnect` en el fixture deja `sim.remaining = 20`).
1. Dos clientes entran en la misma sala y empiezan una partida con bots.
2. A los 4 s de partida, el cliente B se apunta su índice, su puntuación y su personaje, y cierra la conexión con `Net.leave_server()` **sin** `leave_room`.
3. El cliente A comprueba que la partida sigue: el `elapsed` de los snapshots sube.
4. A los 5 s, B se vuelve a conectar y hace `rejoin`.
5. B comprueba que tiene el mismo índice, la misma puntuación (o más) y el mismo personaje, y que vuelve a recibir snapshots.
6. Los dos acaban la partida y coinciden en el ranking, como en `test_network_match.gd`.

**Otro caso:** un tercer cliente se cae y **no** vuelve. A los 20 s se hace "puff" y la sala sigue.

**Tests unitarios** en `run_tests.gd`:
- el token no sale en `public_state()`;
- `rejoin` con un token falso da error;
- `rejoin` después de 20 s da error.

**Prueba a mano** (apúntala en la bitácora):
- dos navegadores con Caddy local, como en 15h;
- en uno, DevTools → Network → **Offline** 5 s en mitad de la partida y luego **No throttling** → vuelve solo;
- recarga la página en el lobby → vuelves a la sala.

## Al terminar

- Un commit por bloque: `Fase 15f-1: …`, `Fase 15f-2: …`, etc.
- **Entrada en `docs/BITACORA.md`**, dentro de "Registro de Codex", con:
  - qué has hecho;
  - el resultado de cada prueba;
  - qué tienen que probar los humanos.
- `push` a `main` **solo con todas las pruebas en verde**.
- Avisa a Joel y Miquel. El servidor de Oracle se pondrá al día solo en 10 minutos.
