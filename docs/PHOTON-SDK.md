# SDK local de Photon Fusion Godot

El proyecto usa el SDK oficial Fusion Godot **3.0.0 Preview Build 684**, descargado como
`Photon-Fusion-Godot4.6-3.0.0-Preview-684.7z`. El contenido se instala en `addons/fusion/`.
Ese directorio está ignorado por Git porque Fusion es software propietario; cada checkout
debe descargarlo desde Photon e instalarlo localmente antes de abrir o exportar el proyecto.

`project.godot` configura App ID, versión, región europea y simulación Client-Server
(`fusion/simulation/mode = 1`). `PhotonSession` crea salas privadas de cuatro jugadores y une
invitados mediante el código de cinco caracteres que muestra el lobby.

En Windows, el lobby copia por separado el código o un enlace `voodoocombo://join/CODIGO`.
El lanzador de un solo archivo registra ese protocolo en el perfil actual y pasa el código al juego,
que entra directamente en la sala Photon.

## Estado de integración

El SDK carga en Godot 4.7.2. El anfitrión crea `ServerMain` dentro de su proceso y ejecuta
`MatchSim`; los invitados envían acciones e inputs al master client mediante RPC de Fusion. Los
estados de sala, eventos y snapshots viajan por Fusion. ENet sigue atendiendo la red local y el
servidor WebSocket antiguo ya no se usa en JUGAR online.

La prueba de integración conectó dos procesos Godot al Cloud europeo, creó y unió una sala,
marcó jugadores listos, votó arena, empezó la simulación, envió inputs y recibió snapshots en el
cliente. Falta la comprobación humana final desde dos redes domésticas y revisar movimiento,
latencia y desconexión del anfitrión.

El SDK descargado incluye binarios de Windows para editor y exportación; el ejecutable Windows
se debe exportar desde este checkout, donde `addons/fusion/` está instalado. Los binarios web
están presentes, pero esa exportación no está habilitada ni verificada. La versión es Preview y
puede cambiar.
