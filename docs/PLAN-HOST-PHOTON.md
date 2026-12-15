# Plan de salas alojadas por jugadores con Photon

## Decisión

El jugador que crea una sala ejecuta `MatchSim` y decide el resultado. Photon Fusion conecta a los jugadores mediante Photon Cloud y proporciona salas y transporte. Se propone la topología **Client-Server / Client-Host**. Firebase queda reservado para funciones de cuenta o datos persistentes si se necesitan. No hace falta duplicar el registro de salas en Firebase.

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

1. Instalar el SDK y configurar el App ID. El adaptador inicial está en `net/photon_session.gd` y permanece separado de la red activa hasta disponer del SDK.
2. Integrar creación y entrada en `scenes/lobby/online_lobby.gd` y vincular el adaptador desde `Net`.
3. Extraer de `net/server_main.gd` la lógica que necesita el anfitrión local. Reutilizar `RoomDirectory`, `LobbyRules` y `MatchSim`. Adaptar los identificadores de jugador y la validación del remitente a Photon.
4. Integrar entradas, estados, eventos, votación y revancha. Gestionar desconexiones y errores de conexión.
5. Validar dos equipos en redes distintas y las exportaciones. Cuando Photon cubra las partidas online, retirar el transporte WebSocket propio y los scripts de despliegue que queden sin uso. Conservar ENet para LAN mientras siga utilizándose.

## Referencias

- [Photon Fusion Godot, topologías](https://doc.photonengine.com/fusion-godot/v3-client-server/getting-started/choose-topology)
- [SDK y requisitos](https://doc.photonengine.com/fusion-godot/v3-client-server/getting-started/sdk-download)
- [Conexión y salas](https://doc.photonengine.com/fusion-godot/v3-client-server/manual/connection)
