# Cocina — primera jornada

Juego incremental de cocina en primera persona, en Godot 4.7.2 y GDScript. Conserva las tres estaciones en pixel art: **Tabla**, **Sartén** y **Cliente**.

## Jugar

1. Abre `project.godot` en Godot y pulsa **F5**.
2. Ve a **Cliente** y acepta el pedido.
3. En **Tabla**, corta hasta completar la preparación.
4. Ve a **Sartén** y empieza a cocinar. Puedes visitar otras estaciones mientras se cocina.
5. Da la vuelta cuando lo indique la barra para ganar propina. Es opcional: la comida no se quema.
6. Cuando esté listo, vuelve a **Cliente** y sirve el plato para cobrar.
7. Entre pedidos, compra mejoras de cuchillo, sartén o vajilla y acepta el siguiente pedido.

El primer plato necesita cuatro cortes y ocho segundos de cocción y paga 12 monedas, o 15 si se gana la propina. Dos platos básicos permiten comprar el primer cuchillo. Las setas se desbloquean tras cuatro entregas; el arroz, tras doce. La primera meta son 24 platos y después se puede seguir jugando. Los valores son una primera propuesta de balance para probar y ajustar.

El progreso se guarda automáticamente en `user://cooking_progress.json`, con copia de respaldo. Al volver se conserva el pedido, el dinero y el equipo. La cocción no avanza con el juego cerrado. Los ajustes se guardan por separado en `user://settings.cfg`.

## Pausa y ajustes

**Esc** o **Pausa** detiene el juego y abre Reanudar, Ajustes y Salir. Salir pide confirmación. Esc desde Ajustes o la confirmación vuelve a Pausa. Tab, flechas y Enter/Espacio permiten manejar los menús con teclado.

Los ajustes incluyen volumen general, música, efectos, pantalla completa, sincronización vertical, movimiento ambiental y restablecimiento. Las acciones de cocina tienen efectos sonoros originales generados por el juego, en el bus SFX. No hay música de fondo todavía.

## Desarrollo

```sh
godot --path .
```

En Cloud, si las carpetas personales no permiten escritura:

```sh
mkdir -p /workspace/.juego-runtime/{cache,data,config}
export XDG_CACHE_HOME=/workspace/.juego-runtime/cache
export XDG_DATA_HOME=/workspace/.juego-runtime/data
export XDG_CONFIG_HOME=/workspace/.juego-runtime/config
cd /workspace/Juego
```

La aplicación gráfica se inicia desde un terminal del escritorio Cloud para heredar su conexión a la pantalla. Las pruebas sin pantalla se pueden lanzar desde la terminal de automatización.

## Pruebas

Importar recursos primero:

```sh
godot --headless --path . --editor --import
```

Usar `XDG_DATA_HOME=/tmp/juego-test-data` para ejecutar pruebas sin modificar una partida personal. Prueba del ciclo jugable y regresiones de navegación, pausa y salida:

```sh
godot --headless --path . --script res://tests/gameplay_smoke.gd
godot --headless --path . --script res://tests/navigation_smoke.gd
godot --headless --path . --script res://tests/pause_smoke.gd
godot --headless --path . --script res://tests/quit_smoke.gd
```

Cada prueba termina con código distinto de cero cuando falla; hay que revisar también los errores de Godot. Las pruebas de navegación envían eventos GUI de ratón, no solo señales de botones.

## Archivos

- `scenes/kitchen.tscn` y `scripts/kitchen.gd`: escena principal y navegación.
- `scripts/game_session.gd`: pedidos, recetas, reloj, dinero, mejoras y guardado.
- `scripts/gameplay_ui.gd`: interfaz de la jornada.
- `scripts/game_audio.gd`: efectos sonoros sintetizados originales.
- `scripts/ambience.gd` y `assets/shaders/ambient.gdshader`: ambiente de la cocina.
- `scenes/pause_menu.tscn`, `scripts/pause_menu.gd` y `scripts/settings_store.gd`: pausa y preferencias.
- `docs/GAMEPLAY_DESIGN.md`: reglas y criterios de aceptación de la jornada.
- `BASES_DEL_JUEGO.md`: bases y evolución del concepto.
- `AGENTS.md`: skills obligatorias y reparto automático de trabajo entre modelos.

## Arte y alcance

El atlas `assets/kitchen_concept.png` adapta el boceto aprobado mediante generación de imagen. Las manos, los utensilios y el cliente siguen siendo parte de las ilustraciones de las tres vistas. El ambiente y la interfaz se dibujan en capas separadas; todavía no hay animaciones completas del personaje ni imágenes distintas por receta. El escalado del viewport es entero para mantener píxeles uniformes.

La fuente Pixelify Sans procede de Google Fonts bajo la licencia OFL incluida en `assets/fonts/OFL.txt`. Las skills instaladas y sus licencias están documentadas en `.agents/skills/SOURCES.md`. No se requieren plugins, cuentas ni servicios externos para jugar.

Capturas de la jornada: [Tabla](docs/jornada-tabla.png), [Sartén](docs/jornada-sarten.png), [Cliente y mejoras](docs/jornada-cliente.png).
