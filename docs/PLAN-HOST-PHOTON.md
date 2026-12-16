# Plan de salas alojadas por jugadores con Photon

## Decisión

El jugador que crea una sala ejecuta `MatchSim` y decide el resultado. Photon Fusion conecta a los jugadores mediante Photon Cloud y proporciona salas y transporte. Se propone la topología **Client-Server / Client-Host**. Firebase queda reservado para funciones de cuenta o datos persistentes si se necesitan. No hace falta duplicar el registro de salas en Firebase.

## Estado (16/12/2026)

Implementada la topología Client-Host en Windows: el creador inicia `ServerMain` dentro de su propio juego; `MatchSim` queda autoritativo en ese proceso. Photon Fusion Cloud gestiona el matchmaking privado por código y los RPC para solicitudes, lobby, inputs, eventos y snapshots. ENet conserva el modo LAN. Se verificó una sala y un inicio de partida con dos procesos Godot conectados a la región europea. Pendiente validar dos redes domésticas, el ejecutable exportado en dos PCs y la salida inesperada del anfitrión.

La configuración de invitados y perfiles de Firebase se documenta en `FIREBASE-INVITADOS.md`.

## Requisitos y límites

- Photon documenta Fusion Godot 3 como una versión preliminar para Godot 4.6 o posterior. El proyecto declara Godot 4.7. Hay que comprobar la compatibilidad del binario concreto con las exportaciones Windows y web antes de migrar.
- Crear una aplicación Fusion versión 3 en el [panel de Photon](https://dashboard.photonengine.com/) y obtener su App ID. Descargar el SDK oficial e instalar `addons/fusion/` según la guía. No publicar el SDK en Git sin revisar sus condiciones de distribución.
- La conexión utiliza Photon Cloud. Revisar las cuotas, tráfico y precio de Fusion antes de activar facturación. El App ID identifica la aplicación y no sustituye un secreto de servidor.
- La autoridad del anfitrión permite que ese jugador altere su partida. No usar sus resultados para clasificaciones competitivas de confianza sin validación externa.

## Flujo previsto

1. Conectar con Photon y crear una sala privada de hasta cuatro jugadores con un código aleatorio. Separar versiones incompatibles.
2. Los invitados introducen el código. Photon comunica las entradas al anfitrión, que valida las acciones mediante las reglas existentes.
3. El anfitrión ejecuta la simulación y distribuye estados y eventos. Mantener predicción local y comprobar la latencia real.
4. Si el anfitrión abandona, cerrar la partida con un mensaje y permitir volver al menú. Evaluar migración de anfitrión en una fase posterior.

## Orden de integración

1. Instalar el SDK y configurar el App ID — hecho localmente; el SDK está excluido de Git por licencia.
2. Integrar salas en el lobby y el adaptador desde `Net` — hecho.
3. Ejecutar `ServerMain`, `RoomDirectory`, `LobbyRules` y `MatchSim` en el anfitrión; transportar solicitudes a través de Fusion — hecho.
4. Integrar entradas, estados, eventos, votación, snapshots, revancha y errores — hecho.
5. Probar dos PCs en redes diferentes, revisar el ejecutable Windows exportado y pulir la desconexión del anfitrión — pendiente de validación humana final.

## Referencias

- [Photon Fusion Godot, topologías](https://doc.photonengine.com/fusion-godot/v3-client-server/getting-started/choose-topology)
- [SDK y requisitos](https://doc.photonengine.com/fusion-godot/v3-client-server/getting-started/sdk-download)
- [Conexión y salas](https://doc.photonengine.com/fusion-godot/v3-client-server/manual/connection)
