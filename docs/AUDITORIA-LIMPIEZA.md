# Auditoría de limpieza

## 17/12/2026 — VoodooCombo 0.26.7

Registro de la revisión y de cualquier eliminación, para poder reconstruir elementos si hiciera falta.

### Cachés regenerables identificadas

- `.godot/` — caché de importación y clases de Godot (84 MB), regenerable.
- `.godot-tmp/` — logs y resultados temporales de pruebas de red (menos de 1 MB), regenerables.
- `tools/distribution/launcher/bin/` — salida compilada de .NET (288 MB), regenerable con `dotnet publish`.
- `tools/distribution/launcher/obj/` — temporales de compilación de .NET (181 MB), regenerables con `dotnet publish`.

**No se ha borrado ningún archivo.** El intento de retirar estas carpetas fue bloqueado por la política del entorno. No se han tocado código, assets fuente, pruebas, datos de balance, configuración de Firebase ni el SDK de Photon.

### Código retirado

- `scenes/main/main.gd`: función privada `_build_server_settings()` y sus etiquetas `server_oracle`, `server_lan` y `server_pc` de `assets/ui/online_strings.json`. La búsqueda global solo encontraba la definición de la función y sus referencias internas; no existía ningún punto que la llamara. Se conserva en Git en el commit previo `301f7f4` por si hubiera que recuperarla.

### Elementos grandes conservados para decidir

- `build/` (aprox. 3,9 GB): contiene el ejecutable de entrega, la DLL de Fusion, el motor, plantillas de exportación, datos de balance y resultados de pruebas. No se ha eliminado porque varias piezas sirven para generar o recuperar la distribución.
- `addons/fusion/` (aprox. 102 MB): SDK local propietario necesario para compilar/probar el online; no está versionado en Git.
- `outputs/` (aprox. 0,7 MB): informe Excel de balance generado para el usuario.

- `build/templates-extract/templates/`: se conserva la plantilla Windows x64 Release/Debug y sus ejecutables de consola. Se propuso retirar los paquetes Android, iOS, Linux, macOS y web, además de las plantillas Windows x86/ARM64; también `export_templates.tpz` (archivo completo duplicado de las plantillas extraídas) y `godot.zip` (paquete del motor ya extraído). La eliminación de esos archivos también fue bloqueada por la política del entorno; siguen presentes.

### Alcance de la revisión

Las carpetas de Godot y .NET se regeneran desde el proyecto. El resto de los elementos de distribución y datos queda pendiente de una decisión explícita antes de borrar nada.
