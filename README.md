# Cocina — primer prototipo

Prototipo en Godot 4.7.2 y GDScript. Tres imágenes en primera persona y botones funcionales **Tabla**, **Sartén** y **Cliente**. Empieza en Tabla. También se puede recorrer los botones con Tab y activarlos con Enter o Espacio.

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
- `docs/prototype_screenshot.png`: captura del prototipo ejecutándose en Godot.
- `BASES_DEL_JUEGO.md`: concepto y propuestas pendientes.
- `AGENTS.md`: uso obligatorio de las skills pertinentes al trabajar con Godot.

Las manos, utensilios, cliente, monedas y etiquetas forman parte de imágenes estáticas; los recuadros inferiores tienen botones de Godot encima. Todavía no hay mecánicas de cocina, economía ni animaciones.
