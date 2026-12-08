# Pibby: Apocalypse en Android

Esta rama (`android-port`) adapta el proyecto a Android tomando como base el port
[TheLeerName/FNF-PsychEngine-android](https://github.com/TheLeerName/FNF-PsychEngine-android).

> Estado: **sin compilar ni probar en un dispositivo** (el cambio se hizo sin toolchain de Haxe/Android).
> Espera errores de compilación menores en la primera build; la sección "Qué cambió" dice dónde buscar.

## Compilar

Versiones usadas por el repo de referencia (y compatibles con las de tu `Project.xml`):

- Haxe **4.2.5**
- JDK **11**, Android NDK **r15c**, Android SDK (API 34, Build-Tools 34, Platform-Tools)

```
haxelib install hxcpp 4.2.1
haxelib install lime 8.0.2
haxelib install openfl 9.2.2
haxelib install flixel 5.2.2
haxelib install flixel-addons 3.0.2
haxelib install flixel-ui
haxelib install hscript
haxelib install actuate 1.9.0
haxelib git linc_luajit https://github.com/TheLeerName/linc_luajit
haxelib run lime setup
haxelib run lime setup android      # te pide las rutas del SDK, NDK y JDK
```

`linc_luajit` tiene que ser el fork de TheLeerName: el original no compila para Android.
`hxCodec` y `discord_rpc` no hacen falta en Android (los videos y Discord están desactivados ahí).

Después:

```
lime build android      # genera el APK en export/release/android/bin/app/build/outputs/apk
lime test android       # compila, instala y abre en un dispositivo conectado
```

## Dónde van los mods

El juego lee y escribe en una carpeta propia de la app. En Android 11+ no pide ningún permiso (no se usa "Acceso a todos los archivos": Android cierra la app cada vez que se concede). En Android 6-10 pide el permiso de almacenamiento normal:

```
/storage/emulated/0/Android/media/<package>/
```

`<package>` es el `package` de `Project.xml` (ahora `com.shadowmario.psychengine`; cámbialo si quieres un id propio).
Los mods van en `.../mods/`. Los archivos de esa carpeta tienen prioridad sobre los que van dentro del APK.

## Controles

- **Canción:** 4 zonas táctiles de pantalla completa (izquierda, abajo, arriba, derecha), con multitoque.
- **Menús:** un swipe = una pulsación de flecha (como en el FNF oficial: un toque solo dispara un swipe, aunque arrastres lejos), toque corto = aceptar.
- **Modo dev (pantalla de título):** 8 swipes `↑ ↑ ↓ ↓ ← → ← →` y un toque (el Konami de PC sin B ni A, como en FunkinCrew). Vibra en cada paso correcto y suena el glitch al activarse.
- **Easter egg de Freeplay (No Hero Remix):** 8 swipes hacia arriba en la pantalla de Freeplay, en menos de 4.5 s (3 s en PC). El teléfono vibra cada vez más fuerte con cada swipe.
- **Botón atrás de Android:** volver / pausar.

Mientras suena una canción los gestos de menú se desactivan, para que los dedos sobre las zonas no naveguen nada.
Las zonas se pueden hacer menos visibles con `alphaReleased` en `source/input/Hitbox.hx`.

## Editores en móvil

Con el modo dev activado (ver arriba) aparece un botón **EDITORS** arriba a la izquierda del menú principal (en PC es la tecla 7).

- **Teclas en pantalla** (`source/input/VirtualKeys.hx`): cada editor muestra botones con las teclas que usa (W/A/S/D, Q/E, flechas, espacio, enter, esc...). Mantén pulsado para mantener la tecla. Los marcados como modificadores (`SHIFT`, `CTRL`, `ALT`) se activan con un toque y se sueltan con otro. El botón `HIDE`/`KEYS` del centro las esconde si tapan algo. El botón atrás de Android hace de `ESC`.
  Los botones envían eventos de teclado reales, así que los editores no se reescribieron: cada uno solo declara qué botones quiere (`addVirtualKeys([...], [...])` al final de su `create`). En el repo de referencia (matthewfro18/FNF-PsychEngine-Mobile) la idea es la misma pero editando cada comprobación de tecla; aquí se hizo por eventos para no tocar miles de líneas.
- **Campos de texto:** al tocar uno se abre el teclado de Android (`textInputEnabled`).
- **Guardar:** no hay diálogo de "guardar como" en móvil, así que los editores guardan en `Android/media/<package>/saves/<nombre>.json` y muestran la ruta arriba (`source/SaveFile.hx`). Copia el archivo a tu mod desde un gestor de archivos.
- **Cargar:** los botones "Load ..." de los editores de semana, diálogo y personajes de menú/diálogo están ocultos en móvil, porque abrían el diálogo de archivos de PC. Los personajes y charts de los mods se siguen cargando por nombre.
- **Vista previa del chart editor** (`EditorPlayState`): usa las 4 zonas táctiles de la canción y un botón `ESC`.

Sin probar en un teléfono. Lo que más puede fallar:
- Que tocar los campos del editor no llegue como clic (los editores usan el ratón; Android convierte el toque en clic, pero no pude comprobarlo).
- Que el teclado de Android escriba letras raras (el campo recibe las teclas como eventos de teclado normales).
- Que un botón virtual también haga clic en el editor que tiene debajo; si pasa, usa `HIDE` o mueve esa zona.

## Qué cambió

| Archivo | Cambio |
|---|---|
| `Project.xml` | `MODS_ALLOWED`/`LUA_ALLOWED` también en Android, `android_src` en el classpath solo para Android, SDK 34 y permisos de almacenamiento |
| `android_src/sys/FileSystem.hx`, `android_src/sys/io/File.hx` | Copiados del repo de referencia: las rutas relativas apuntan a la carpeta externa de la app. Solo se compilan en Android |
| `android_src/AssetsOverlay.hx` | **Nuevo.** Hace que `FileSystem`/`File` también vean los archivos embebidos en el APK (`assets/...`). Sin esto, los ~100 usos de `FileSystem` del juego no encontrarían nada |
| `source/input/*` | **Nuevo.** `Hitbox` (zonas táctiles, basado en el de referencia), `Gesture`/`Swipe`/`TapInput` (swipes y toque) |
| `source/Controls.hx` | `bindInput`/`unbindInput`, swipes → `ui_*`, toque → `accept`, botón atrás de Android |
| `source/PlayState.hx` | Crea los hitboxes en móvil; `startedCountdown` pasa a ser público; shaders sin `120` fijo |
| `source/Paths.hx` | Sonidos: en Android se cargan como assets del APK (antes `Sound.fromFile('./assets/...')`, que no existe en Android) |
| `source/FunkinLua.hx` | En Android el script Lua se lee con `File.getContent` y se ejecuta con `dostring` |
| `source/flixel/addons/display/FlxRuntimeShader.hx` | GLSL por defecto `100` en Android (GLES2 no acepta `#version 120`) |
| `source/ClientPrefs.hx`, `options/GameplaySettingsSubState.hx` | "Controller Mode" siempre activo en móvil y oculto en opciones |
| `source/TitleState.hx`, `source/Main.hx` | El botón atrás no cierra la app; sin cursor aleatorio en móvil (recargaba un gráfico cada frame) |

## Limitaciones conocidas

- **Videos:** `VIDEOS_ALLOWED` sigue siendo solo `web`/`windows`, así que en Android las cutscenes en video se saltan.
- **Tamaño:** `assets/` pesa ~780 MB y va dentro del APK. Funciona por instalación directa, pero puede dar problemas de memoria/instalación en dispositivos justos.
- **Shaders:** los de `RuntimeShaders.hx` usan sintaxis compatible con GLSL 1.00, pero los shaders de mods escritos para `#version 120` pueden necesitar ajustes.
- La pantalla de remapeo de teclas no está adaptada al tacto.
- **Cheats/`CheatingState`:** usa `Sys.exit`; en Android cierra la app.

## Si el juego se cierra al abrir

Desde esta versión el juego deja registros en `Android/media/<package>/crash/`:
- `startup.log`: una línea por arranque (versión de Android y ABI). Si no existe, el proceso murió antes de llegar a Java/Haxe (fallo nativo).
- `java_crash.txt`: excepciones de Java que cierran la app.
- `PibbyApocalypse_<fecha>.txt`: errores de Haxe.

Si no aparece nada, `adb logcat -b crash` justo al abrir muestra el fallo nativo.
