# Cocina — primer prototipo

Prototipo en Godot 4.7.2 y GDScript. Tres vistas en primera persona con ambiente animado y botones funcionales **Tabla**, **Sartén** y **Cliente**. Empieza en Tabla. También se puede recorrer los botones con Tab y activarlos con Enter o Espacio.

## Abrir

Importar `project.godot` en Godot y pulsar **F6** sobre `scenes/kitchen.tscn` o **F5** para ejecutar el proyecto. Por terminal:

```sh
godot --path .
```

En este entorno Cloud, si las carpetas personales no permiten escritura, preparar estas rutas antes de ejecutar el editor, juego o pruebas:

```sh
mkdir -p /workspace/.juego-runtime/{cache,data,config}
export XDG_CACHE_HOME=/workspace/.juego-runtime/cache
export XDG_DATA_HOME=/workspace/.juego-runtime/data
export XDG_CONFIG_HOME=/workspace/.juego-runtime/config
cd /workspace/Juego
```

Ejecutar la aplicación desde un terminal del escritorio Cloud para heredar su conexión gráfica. La terminal de automatización admite las pruebas sin pantalla.

## Validación

```sh
godot --headless --path . --editor --import
godot --headless --path . --script res://tests/navigation_smoke.gd
```

La prueba envía seis clics reales al sistema GUI de Godot, comprueba los tres recortes de imagen y la selección de botones, y verifica que clicar el fondo no navega. Devuelve error si falla alguna comprobación.

## Estructura

- `scenes/kitchen.tscn`: imagen y zonas de navegación editables.
- `scripts/kitchen.gd`: selección de pantalla y recorte del atlas.
- `assets/kitchen_concept.png`: adaptación del boceto aprobado, generada con IA; tres vistas apiladas de 1024 × 512.
- `docs/prototype_screenshot.jpg`: captura del prototipo ejecutándose en Godot.
- `BASES_DEL_JUEGO.md`: concepto y propuestas pendientes.
- `AGENTS.md`: uso obligatorio de las skills pertinentes al trabajar con Godot.

Las manos, utensilios, cliente, monedas y etiquetas forman parte de imágenes estáticas; los recuadros inferiores tienen botones de Godot encima. El ambiente incluye vapor ascendente, luz cálida que parpadea suavemente y cuatro motas de polvo. La sartén también tiene una variación leve de la llama azul. No hay mecánicas de cocina ni economía.

## Animación ambiental

`Ambience` es una capa independiente que no recibe clics. `scripts/ambience.gd` mantiene poses a 8 fps, coordenadas enteras y ciclos de 24 segundos. `assets/shaders/ambient.gdshader` limita los cambios de luz a los faroles y al fuego. No deforma la ilustración. El vapor es una capa de clusters independiente. La ventana inicial usa la resolución nativa 1024 × 512 y el escalado es entero, para evitar píxeles desiguales.

Desactivar `motion_enabled` en el nodo Ambience congela el ambiente. No requiere plugins, Python ni servicios externos para jugar.

Skills nuevas: [Pixel Art Studio](https://github.com/Gamezxz/pixel-art-studio), para paleta, clusters y timing, y `shader-basics` de GodotPrompter para el shader de Godot. Los efectos están implementados en GDScript/shader conservando el bitmap aprobado, sin ejecutar las herramientas Python de la skill.

Muestra de movimiento renderizada por Godot: [ambiente.mp4](docs/ambiente.mp4) (8 segundos). Decisiones artísticas y límites en [AMBIENT_ART.md](docs/AMBIENT_ART.md).

Revisión visual: ilustraciones refinadas con contornos más definidos y menos textura difusa; se conserva el diseño de las tres estaciones.


## Pausa y ajustes

- **Esc** o botón **Pausa**: detener el juego y abrir el menú.
- **Reanudar**: volver a la misma estación; **Esc** también reanuda desde el menú principal de pausa.
- **Ajustes**: volumen general, música, efectos, pantalla completa, sincronización vertical y movimiento ambiental. Se aplican y guardan automáticamente en `user://settings.cfg`.
- **Restablecer**: recuperar los valores iniciales.
- **Salir del juego**: pedir confirmación antes de cerrar. **Cancelar** o **Esc** vuelve al menú de pausa.
- **Tab**, flechas y **Enter/Espacio** permiten manejar el menú con teclado. **Esc** desde Ajustes vuelve a Pausa.

La cocina y el ambiente se detienen mientras el menú permanece operativo. Los buses de volumen están preparados para el futuro audio; todavía no hay pistas ni efectos sonoros en el prototipo. Los ajustes son independientes de una futura partida guardada.

Pruebas del menú (usar una carpeta XDG_DATA_HOME de prueba para no cambiar las preferencias personales):

```sh
XDG_DATA_HOME=/tmp/juego-menu-tests godot --headless --path . --script res://tests/pause_smoke.gd
XDG_DATA_HOME=/tmp/juego-menu-tests godot --headless --path . --script res://tests/quit_smoke.gd
```

Interfaz: `scenes/pause_menu.tscn` y `scripts/pause_menu.gd`; preferencias: `scripts/settings_store.gd` (autoload AppSettings). Fuente Pixelify Sans de Google Fonts bajo licencia OFL incluida en `assets/fonts/OFL.txt`.
