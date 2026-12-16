# SDK local de Photon Fusion Godot

El proyecto usa el SDK oficial Fusion Godot **3.0.0 Preview Build 684**, descargado como
`Photon-Fusion-Godot4.6-3.0.0-Preview-684.7z`. El contenido se instala en `addons/fusion/`.
Ese directorio está ignorado por Git porque Fusion es software propietario; cada checkout
debe descargarlo desde Photon e instalarlo localmente antes de abrir o exportar el proyecto.

`project.godot` habilita simulación Client-Server (`fusion/simulation/mode = 1`) y carga
`PhotonSession`. El adaptador configura el App ID de la aplicación del proyecto, región europea,
conexión de invitados y operaciones básicas para crear salas privadas de cuatro jugadores o
entrar mediante código de seis caracteres.

## Estado de integración

El SDK carga en Godot 4.7.2 y el singleton `Fusion` queda disponible. Este bloque instala y
configura el SDK sin cambiar el transporte activo del juego: el lobby, la simulación autoritativa,
las entradas, los snapshots y los eventos siguen usando `Net`/Godot RPC. Por tanto, las partidas
entre hogares todavía no están migradas a Fusion. El siguiente bloque debe tender el puente RPC,
ejecutar `MatchSim` dentro del proceso anfitrión y probar dos clientes reales antes de retirar el
servidor WebSocket.

El SDK descargado incluye binarios de Windows para editor y exportación. Los binarios web están
presentes en el archivo, pero su exportación debe verificarse por separado antes de habilitarla.
La versión es Preview y puede cambiar.
