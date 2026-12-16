# Firebase para perfiles de invitados

## Alcance

Photon aloja las salas y transporta la partida, según `PLAN-HOST-PHOTON.md`. Firebase Authentication identifica al invitado y Cloud Firestore guarda su perfil. Las partidas con bots y en LAN deben seguir funcionando sin conexión a Firebase.

## Configuración

- Proyecto de Firebase `voodoocombo-aaaa17fc`.
- Authentication tiene habilitados los proveedores anónimo, correo con contraseña y Google.
- La configuración declarativa está en `firebase.json` y `.firebaserc`.
- `firestore.rules` limita la lectura, escritura y eliminación de cada documento `profiles/{uid}` a su propietario autenticado. Valida los campos básicos del perfil.
- La aplicación web registrada permite obtener la configuración pública del cliente. El identificador de aplicación y la API key de Firebase para clientes no son credenciales administrativas. Nunca se deben incluir claves de cuentas de servicio ni tokens de usuario en Git.

Para consultar la configuración del cliente se puede usar `firebase apps:list --project voodoocombo-aaaa17fc` y después `firebase apps:sdkconfig WEB <APP_ID> --project voodoocombo-aaaa17fc`.

## Perfil previsto

Cada documento contiene `schema_version` con valor 1, `nick`, `character`, `xp`, `games`, `wins`, `medals` y `cosmetics`. El identificador del documento es el UID de Firebase Authentication. Las reglas permiten obtener, crear, actualizar y eliminar únicamente el perfil propio. El resto del acceso queda denegado.

Los datos escritos por el cliente son modificables por el jugador. No deben utilizarse como resultados competitivos verificados. El anfitrión de Photon tampoco constituye una autoridad de confianza para clasificaciones públicas.

El invitado necesita conservar su sesión de Firebase para recuperar el mismo UID. Si pierde la sesión, no puede recuperar ese perfil mediante el nombre. Al crear una cuenta desde el invitado se vincula el correo al mismo UID.

## Uso en Godot

En el menú principal, abre **Cuenta**. Puedes continuar como invitado, vincular el perfil actual a Google desde el navegador del sistema, crear una cuenta con correo o iniciar sesión con un correo existente. El flujo nativo de Google usa OAuth 2.0 con PKCE y un callback loopback en `127.0.0.1`; el juego no pide la contraseña de Google dentro de la ventana del juego. El perfil invitado mantiene el mismo UID al vincular Google. El juego conserva el perfil local y sincroniza los cambios con Firestore cuando hay una sesión. Si falla la conexión, vuelve a intentar los cambios pendientes cada 30 segundos. También se puede solicitar la sincronización desde la pantalla de cuenta.

El proyecto tiene un cliente OAuth de tipo **Aplicación de escritorio** y su ID público está en `firebase/google_oauth_client_id` dentro de `project.godot`. Firebase Authentication tiene Google activado con el correo de soporte indicado en `firebase.json`; la audiencia OAuth está en producción. Si se cambia esta configuración, despliega con `firebase deploy --only auth --project voodoocombo-aaaa17fc`.

El intercambio de código PKCE también envía el `client_secret` que Google genera para el cliente de escritorio. Google solo permite descargar cada secreto al crearlo; guárdalo localmente en `%LOCALAPPDATA%\VoodooCombo\google-oauth-client-secret.txt`. `tools/distribution/export-windows.ps1` lo incorpora temporalmente a `project.godot` para exportar y restaura el archivo al terminar. El valor queda incrustado en el ejecutable distribuido, porque una aplicación de escritorio no puede mantenerlo confidencial. No lo subas a Git ni lo confundas con una clave de cuenta de servicio; esta última nunca debe entrar en el juego.

Al iniciar sesión se recupera el perfil remoto si existe y se guarda una copia del perfil local antes de sustituirlo. Al cerrar sesión se guarda una copia local y se abre un perfil de invitado nuevo. Las copias quedan en `user://profile-backup-*.cfg`.

La sesión se conserva en `user://firebase-session.cfg` con un token de renovación. La contraseña se envía a Firebase mediante HTTPS y no se guarda en el dispositivo. El archivo de sesión contiene una credencial y debe protegerse con los permisos del sistema operativo. Esta implementación utiliza un archivo local de Godot y carece de almacén seguro del sistema.

## Despliegue

Con Firebase CLI y una cuenta con permisos sobre el proyecto, `firebase deploy --only auth,firestore:rules --project voodoocombo-aaaa17fc` publica la configuración. Antes de desplegar reglas en un proyecto nuevo, crear explícitamente la base de datos en la ubicación elegida mediante `firebase firestore:databases:create '(default)' --location europe-southwest1 --project <PROJECT_ID>`. La ubicación queda fijada al crear la base.

## Pruebas

Ejecuta `godot --headless --path . --script res://tests/test_firebase_account.gd` para comprobar el formulario y la conversión de datos. Añade `-- --live` para probar contra Firebase. La prueba en vivo crea una cuenta temporal, vincula el correo, inicia sesión y escribe, lee y elimina su perfil antes de eliminar la cuenta.
