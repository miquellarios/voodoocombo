# AGENTS.md: VoodooCombo (estado actual, v0.26.6)

> Instrucciones para los agentes que programan en este repositorio (Codex, Claude). Describe **cómo es el juego ahora**.
> Si un prompt contradice este archivo, pregunta antes de programar.
> Contexto, decisiones del equipo e historia: `CLAUDE.md`. Resumen para humanos: `README.md`. Registro de cambios: `docs/BITACORA.md`.
> Las versiones antiguas de este archivo (fases 11-17) están en `docs/codex/fase-N/AGENTS.md` y ya no describen el juego.

## 1. Qué es

Party game multijugador hipercasual de 2 a 4 jugadores, hecho en **Godot 4.7.2** con GDScript y el renderer Compatibility.
Muñecos vudú recogen doblones en una arena con trampas durante **90 s** y se pegan con habilidades apuntadas con el ratón.

**Prioridad:** que sea simple y que cada acción se sienta bien (movimiento, lanzar, recibir).
Si una regla no se entiende en 5 segundos, no entra.

## 2. Quién hace qué (diciembre de 2026)

| Parte | Quién |
|---|---|
| **Online desde casa (Photon Fusion + Firebase)** | Photon Fusion Client-Host; el creador de la sala aloja la simulación. Firebase Authentication admite invitado, correo y Google; Firestore guarda perfiles. Google OAuth nativo usa el navegador del sistema y PKCE. |
| Juego, arte, sensación, bots, pantallas, documentación | Claude (con Miquel) hasta la v0.25.0; correcciones y entrega v0.26.0-0.26.6. |

- `main` es la única rama y **siempre tiene que funcionar**. Trabaja en una rama y fusiona cuando pase los tests.

## 3. Reglas del juego (no cambiar sin que lo decida el equipo)

- **Modo:** solo Voodoo Combo. Último en Pie y Codicia 2v2 siguen en el código (`GameConfig.MODES_GUARDADOS`), pero no se ofrecen.
- **Puntos:** doblones que llevas + 5 por cada baja (`KILL_POINTS`).
- **Doblones:** 8 en el suelo a la vez. Combo x2 desde 5 seguidos y x3 ("¡VOODOO COMBO!") desde 12. Los bonus de un doblón se suman con un máximo de 5.
- **Vida:** 3 corazones. Quitan uno los golpes de habilidad, las trampas y la niebla de la zona. Al morir sueltas tus doblones (como mucho 10 monedas) y vuelves a los 3 s por un portal.
- **Tiempo:**
  - lluvia de 10 doblones a los 45 s restantes;
  - la zona se encoge una sola vez, a los 25 s;
  - frenesí a los 15 s (+1 por doblón);
  - **últimos 10 s: cada doblón vale el doble** (`FINAL_RUSH_*`), el reloj late y la música sube.
- **Habilidades:** cada personaje tiene dos, que se apuntan con el ratón (clic izquierdo y derecho; J/K o RB/LB). Los golpes empujan. El dash (espacio) solo mueve y esquiva.
- **Hechizos:** salen de los cofres, hay un solo hueco y se lanzan con E. Son 8: imán, botas, capa, alfiler vudú, nova de escarcha, maldición ovina, anillo y bomba de brea (ver `SpellRules`). Los nombres son originales (antes había tres que recordaban a El Señor de los Anillos).
- **Personajes:** los 12 (`GameConfig.CHARACTER_IDS`) están disponibles desde el inicio; los niveles solo desbloquean cosméticos.
- **Bots:** 3, con dificultad fácil, normal o difícil en la sala local. Los de cuerpo a cuerpo persiguen a un rival cercano cuando tienen el golpe listo; los que van muy por delante se paran a bailar.
- **Cámara:** fija con toda la arena (por defecto). En Ajustes se puede poner la que sigue al jugador.
- **Nada de pago:** sin cajas de botín ni rachas diarias, y sin activar servicios de pago.
- **Todo original:** el arte sale de los scripts de `tools/arte/`; ni nombres ni frases de marcas.

## 4. Arquitectura

```
autoload/   Net (transporte), Profile (nivel, personaje), Settings, I18n (es/ca/en), Sfx (sonidos sintetizados), Fx (textos y parones), SessionLog
core/       reglas puras y simulación determinista: MatchSim, SkillRules, SpellRules, Scoring, ZoneRules, HazardRules,
            LobbyRules, RoomDirectory, ArenaVote, MatchRanking, Puppet (muñeco por piezas), GameConfig (todas las constantes)
net/        server_main (servidor dedicado ENet/WebSocket), client_match (predicción e interpolación), snapshot_codec,
            input_queue, bot_brain, lan_discovery, upnp_mapper, online_config
scenes/     main/main.gd (menú, taquilla, partida, HUD, efectos, podio), lobby/ (sala y votación), settings/
ui/         ThemeBuilder y controles
tools/arte/ scripts de Python, Cairo y Blender que generan todo el arte
tests/      run_tests.gd (núcleo) y pruebas de red, modos y sondas por fase
```

### 4.1 MatchSim: la partida

`core/match_sim.gd` es la única fuente de verdad de una partida. Corre igual en local, en el servidor y en el anfitrión de Photon.

- `setup(config)`, con estas claves:
  - `seed`, `mode` (`"voodoo"`), `arena_id`, `duration` (por defecto 90), `bot_level` y `practice`;
  - `players`: lista de `{name, character, is_bot, peer_id, cosmetics, team, dummy}`.
- `step(delta, inputs)`: `inputs[i]` es `{move: Vector2, aim: Vector2, dash: bool, skill1: bool, skill2: bool, spell: bool}`.
  - En local se llama a 60 Hz (`LOCAL_SIM_TICK`); el servidor, a 30 Hz (`NET_TICK`).
- `snapshot()`: estado completo (jugadores, monedas, `skill_shots`, `skill_zones`, cofres, zona, tiempo…).
  - `net/snapshot_codec.gd` lo comprime para la red (`NET_SNAPSHOT_TICK`, 20 por segundo).
  - Los proyectiles y las zonas viajan enteros, así que una habilidad nueva no necesita cambios de red.
- `pop_events()`: lo que ha pasado en el último paso. Por ejemplo:
  - `coin_taken`, `player_hit`, `player_killed`, `respawned`;
  - `skill_cast`, `skill_hit`, `skill_end`, `dash_started`, `midgame_rain`, `frenzy_started`.
  - La vista (`main.gd`) dibuja y hace sonar todo a partir de estos eventos y del estado, también en el online (`Net.match_events`).
- `disconnect_player(peer_id)`.

La vista **no** decide nada de la partida: el anunciador, el portal, el relleno al morir y el latido final salen solo de eventos y de `remaining`.

### 4.2 Red actual

- `Net` (autoload) envía las peticiones de sala (`create_room`, `join_room`, `lobby_action`), las entradas (`submit_input`, `intent`) y recibe `room_changed`, `snapshot_received` y `events_received`.
- `net/server_main.gd` es el servidor autoritativo: salas con `RoomDirectory`/`LobbyRules`, votación, `MatchSim` por sala, y validación de entradas con `RpcRules` e `InputQueue`.
- **Online desde casa:** Photon Fusion Client-Host conecta los procesos. Quien crea la sala ejecuta `ServerMain` y `MatchSim` dentro de su juego; el resto se une con el código de cinco caracteres. El SDK oficial local de Fusion no se sube a Git.
- **Modos disponibles:** contra bots y online con Photon. ENet + descubrimiento LAN permanecen en el código para compatibilidad y pruebas, pero no se ofrecen dentro del juego. WebSocket queda como despliegue heredado, no como el botón JUGAR online.

## 5. Cómo trabajar

- **Constantes en `GameConfig`**, nunca números sueltos en la lógica. Textos en `I18n`, en los tres idiomas.
- Commits pequeños en castellano. Antes de hacer push: tests en verde.
- Respeta "Reducir movimiento" y "Reducir destellos" (`Settings`) en cualquier efecto nuevo.
- Los assets se exportan al doble de tamaño y se dibujan a escala 0,5. Cada carpeta de `assets/` tiene su `.md`.
- No subas binarios de motor ni builds (`build/` está ignorada).

## 6. Pruebas

```bash
G=/ruta/a/Godot_v4.7.2-stable
$G --headless --path . --import                                   # la primera vez
$G --headless --path . --script res://tests/run_tests.gd          # núcleo: "All VoodooCombo core tests passed"
$G --headless --path . --script res://tests/fase24/stress.gd      # 12 partidas de bots con los 12 personajes: "PROBLEMAS=0"
GODOT=$G bash tools/test-network.sh voodoo ws                     # servidor WebSocket + 5 clientes
GODOT=$G bash tools/test-skills-network.sh ws                     # habilidades por red
```

Exportar para Windows: `$G --headless --path . --export-release "Windows" build/VoodooCombo.exe`.
