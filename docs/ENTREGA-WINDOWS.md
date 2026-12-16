# Entrega de VoodooCombo para Windows

## Archivo para entregar

Entrega solo `build/distribution/VoodooCombo.exe` (publicado en [GitHub Releases](https://github.com/miquellarios/voodoocombo/releases/latest)). Al abrirlo, muestra el progreso de preparación, guarda el juego y la extensión nativa de Photon en `%LOCALAPPDATA%\VoodooCombo\Game` y arranca el juego. No hace falta que el profesor descomprima archivos, instale Godot, ni coloque DLLs. Al volver a abrir el mismo archivo, compara las versiones guardadas y arranca el juego.

Se puede borrar la carpeta `%LOCALAPPDATA%\VoodooCombo` para quitar los archivos que prepara el lanzador.

## Cómo generar el archivo

Primero instala el SDK oficial Photon Fusion Godot en `addons/fusion/` (no se versiona por ser software propietario), instala las plantillas de exportación de Godot 4.7.2 y guarda el secreto OAuth de escritorio en `%LOCALAPPDATA%\VoodooCombo\google-oauth-client-secret.txt`. Después exporta el juego:

```powershell
& .\tools\distribution\export-windows.ps1
dotnet publish tools\distribution\launcher\VoodooComboLauncher.csproj --configuration Release --runtime win-x64 --self-contained true -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=true -p:PublishTrimmed=false -o build\distribution
```

El lanzador integra el ejecutable exportado y la DLL Fusion de Windows. Si cambia el juego o la DLL, vuelve a publicar el lanzador para incorporar la versión nueva. El secreto OAuth va dentro del ejecutable final y puede extraerse de una app de escritorio; el script evita guardarlo en el repositorio y no incluye credenciales de Firebase Admin.

## Comprobación

Se verificó en Windows que el archivo único prepara ambos componentes en la carpeta local y abre la ventana del juego. La partida online requiere Internet y una sala Photon; para comprobar que dos hogares se conectan hay que hacer una prueba final con dos equipos en redes distintas.
