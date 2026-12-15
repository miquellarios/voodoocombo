# Firebase para perfiles de invitados

## Alcance

Photon aloja las salas y transporta la partida, según `PLAN-HOST-PHOTON.md`. Firebase Authentication identifica al invitado y Cloud Firestore guarda su perfil. Las partidas con bots y en LAN deben seguir funcionando sin conexión a Firebase.

## Configuración

- Proyecto de Firebase `voodoocombo-aaaa17fc`.
- Authentication tiene habilitado el proveedor anónimo.
- La configuración declarativa está en `firebase.json` y `.firebaserc`.
- `firestore.rules` limita la lectura y escritura de cada documento `profiles/{uid}` a su propietario autenticado. Valida los campos básicos del perfil.
- La aplicación web registrada permite obtener la configuración pública del cliente. El identificador de aplicación y la API key de Firebase para clientes no son credenciales administrativas. Nunca se deben incluir claves de cuentas de servicio ni tokens de usuario en Git.

Para consultar la configuración del cliente se puede usar `firebase apps:list --project voodoocombo-aaaa17fc` y después `firebase apps:sdkconfig WEB <APP_ID> --project voodoocombo-aaaa17fc`.

## Perfil previsto

Cada documento contiene `schema_version` con valor 1, `nick`, `character`, `xp`, `games`, `wins`, `medals` y `cosmetics`. El identificador del documento es el UID de Firebase Authentication. Las reglas permiten obtener el documento propio y crear o actualizar ese perfil. El resto del acceso queda denegado.

Los datos escritos por el cliente son modificables por el jugador. No deben utilizarse como resultados competitivos verificados. El anfitrión de Photon tampoco constituye una autoridad de confianza para clasificaciones públicas.

El invitado necesita conservar su sesión de Firebase para recuperar el mismo UID. Si pierde la sesión, no puede recuperar ese perfil mediante el nombre. Una futura vinculación de cuenta permitirá recuperar el progreso en otro dispositivo.

## Despliegue

Con Firebase CLI y una cuenta con permisos sobre el proyecto, `firebase deploy --only auth,firestore:rules --project voodoocombo-aaaa17fc` publica la configuración. Antes de desplegar reglas en un proyecto nuevo, crear explícitamente la base de datos en la ubicación elegida mediante `firebase firestore:databases:create '(default)' --location europe-southwest1 --project <PROJECT_ID>`. La ubicación queda fijada al crear la base.

La conexión del juego Godot con Authentication y Firestore requiere una fase de integración adicional. Debe conservar la sesión del invitado, renovar el token, manejar errores de red y resolver conflictos con el perfil local antes de sincronizar progreso.
