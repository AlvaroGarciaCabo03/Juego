# Cocina — prueba de jornada rítmica

Prototipo en Godot 4.7.2 y GDScript. La jornada consiste en dos minijuegos que siguen una pista original a **100 BPM**. Las mejoras se compran después de trabajar y servir.

## Jugar

1. Importa `project.godot` en Godot y pulsa **F5** para abrir `scenes/kitchen.tscn`.
2. Inicia una jornada y escucha los cuatro pulsos de entrada.
3. **Cuchillo:** haz clic en la zanahoria (o pulsa **Espacio**) cuando las marcas se junten sobre la zanahoria. La mano baja el cuchillo y los aciertos separan rodajas.
4. **Sartén:** pulsa el círculo numerado cuando se cierre su aro. El punto pequeño anticipa el siguiente destino. La cuchara arrastra comida y el juicio aparece junto al golpe.
5. Al acabar, **Sirve y cobra**. El resultado de ambos minijuegos determina los platos y el dinero.
6. Al entregar el plato se abre una pantalla propia del árbol de mejoras. Compra niveles y pulsa **Siguiente jornada** para volver a la cocina.

Durante la jornada no hay paneles laterales, puntos ni contadores: solo el engranaje y las señales sobre los alimentos. Las estaciones cambian automáticamente con un fundido visible de 400 ms; no hay barra inferior. La zanahoria utiliza sprites propios y pierde una sección con cada corte acertado.

La prueba dura 21,6 segundos desde el ancla musical (al empezar puede esperar hasta 0,6 s para enganchar el próximo pulso), con cuatro pulsos de entrada y dos mitades de 16 pulsos, de 9,6 segundos cada una. Cada mitad tiene ocho notas. Cada nota puntúa una vez. Mantener una tecla cuenta como una pulsación. Pulsar junto al círculo, dentro de la comida y de la ventana rítmica, falla esa nota. Pulsar fuera de tiempo no la consume.

«Perfecto» da dos puntos y «Bien» da uno. La menor puntuación de las dos estaciones determina la cantidad de platos. Una jornada sin aciertos paga cero monedas. Una jornada perfecta da cuatro platos y, sin mejoras, 40 monedas contando propinas.

## Mejoras y guardado

El árbol tiene tres ramas con dos niveles. Cada segundo nivel exige el primero.

- **Cuchillo** aumenta la ventana de acierto «Bien» para los cortes.
- **Sartén** aumenta la ventana de acierto «Bien» para remover.
- **Vajilla:** aumenta el ingreso por plato.

Las compras solo están disponibles después de servir y cobrar. Los ajustes se guardan en `user://settings.cfg` y el progreso rítmico en `user://rhythm_progress.json`. Cerrar a mitad del trabajo descarta esa ejecución sin cobrar y conserva el progreso anterior. Una jornada terminada pendiente de servicio se puede recuperar y cobrar una vez.

## Pausa y audio

**Esc** o el **engranaje superior** detiene juego y música. Reanudar conserva el mismo punto de la frase. Desde Ajustes o la confirmación de salida, Esc vuelve al menú de pausa. Los ajustes incluyen tres volúmenes, pantalla completa, sincronización vertical y movimiento ambiental.

La pista usa el bus Música y los sonidos de acciones, Efectos. El reloj se obtiene del audio y compensa la latencia de salida. Sin dispositivo de audio se usa el reloj del juego y las señales visuales. Silenciar la música mantiene el pulso del juego. La pista original «La cocina despierta» dura 76,8 s y continúa en bucle al servir, comprar mejoras y empezar otra jornada. El turno se alinea al siguiente pulso, sin reiniciar la canción. La composición reproducible se describe en `assets/audio/README.md`.

## Desarrollo y pruebas

```sh
godot --headless --path . --editor --import
godot --path .
```

En Cloud, si hacen falta rutas escribibles, prepara estas carpetas.

```sh
mkdir -p /workspace/.juego-runtime/{cache,data,config}
export XDG_CACHE_HOME=/workspace/.juego-runtime/cache
export XDG_DATA_HOME=/workspace/.juego-runtime/data
export XDG_CONFIG_HOME=/workspace/.juego-runtime/config
cd /workspace/Juego
```

Ejecuta las pruebas con una carpeta de datos separada de tu partida.

```sh
export XDG_DATA_HOME=/tmp/juego-test-data
godot --headless --path . --script res://tests/gameplay_smoke.gd
godot --headless --path . --script res://tests/integrated_smoke.gd
godot --headless --path . --script res://tests/pan_presentation_smoke.gd
godot --headless --path . --script res://tests/typography_smoke.gd
godot --headless --path . --script res://tests/immersive_smoke.gd
godot --headless --path . --script res://tests/uniform_pixel_smoke.gd
godot --headless --path . --script res://tests/continuous_music_smoke.gd
godot --headless --path . --script res://tests/version_reset_smoke.gd
godot --headless --path . --script res://tests/navigation_smoke.gd
godot --headless --path . --script res://tests/pause_smoke.gd
godot --headless --path . --script res://tests/quit_smoke.gd
```

Cada prueba debe terminar con código 0 y sin errores de Godot. Las pruebas de interacción envían eventos GUI y de teclado; el modelo permite ensayar juicios y límites de tiempo de forma determinista.

## Referencias y alcance

El diseño de interacción integrado está en `docs/INTEGRATED_RHYTHM_DESIGN.md`; el ciclo musical y la economía están en `docs/RHYTHM_DESIGN.md`. `docs/GAMEPLAY_DESIGN.md` conserva la primera propuesta de pedidos y `BASES_DEL_JUEGO.md` registra las decisiones del creador. `AGENTS.md` define las skills y la coordinación entre modelos.

El prototipo alternativo de ingredientes y técnicas se puede abrir ejecutando `scenes/technique_kitchen.tscn` con **F6** desde el editor. Su diseño está en `docs/TECHNIQUE_DESIGN.md`. `index.html` conserva el antecedente web.

Los minijuegos e indicadores se dibujan sobre la cocina. El árbol utiliza su propia escena opaca, con las ramas conectadas y el resumen del servicio. La fuente Pixelify Sans usa la licencia OFL incluida. El juego funciona localmente con Godot.

Cuadrícula actual: [Cuchillo](docs/nitido-cuchillo.png) · [Corte](docs/nitido-corte.png) · [Sartén](docs/nitido-sarten.png) · [Remover](docs/nitido-remover.png). [Banda sonora original](assets/audio/la_cocina_despierta.ogg).

Capturas de la versión anterior: [Guía sobre la zanahoria](docs/inmersivo-zanahoria.png) · [Transición](docs/inmersivo-transicion.png) · [Servicio](docs/inmersivo-servicio.png).

Capturas de la versión anterior: [Cuchillo levantado](docs/integrado-cuchillo-arriba.png) · [Corte](docs/integrado-corte.png) · [Círculo de sartén](docs/integrado-sarten.png) · [Remover](docs/integrado-remover.png) · [Cocina y engranaje](docs/pausa-arbol-cocina.png) · [Servicio](docs/pausa-arbol-servicio.png) · [Árbol de mejoras](docs/pausa-arbol-mejoras.png) · [Pausa](docs/pausa-arbol-pausa.png)

La pantalla de mejoras oculta completamente la cocina y el comensal. El engranaje de pausa está disponible arriba durante el trabajo y entre jornadas.

Regresión del prototipo alternativo de técnicas: `godot --headless --path . --script res://tests/technique_smoke.gd`. Esta prueba abre su propia escena y no cambia la escena principal.

La pantalla independiente se define en `scenes/upgrade_screen.tscn` y `scripts/upgrade_screen.gd`; las tarjetas de nivel se reutilizan desde `scenes/upgrade_card.tscn`.


## Progreso durante el prototipado

Por petición del creador, el primer arranque de cada versión nueva empieza desde cero: monedas, jornadas, mejoras y servicios pendientes. Los ajustes personales se conservan. Cerrar y abrir de nuevo **la misma versión** sigue conservando la partida.

Para publicar una versión nueva, cambiar `application/config/version` en `project.godot`. `ProgressVersion` contrasta el identificador con un marcador en `user://` antes de que se cargue la partida. La limpieza solo afecta a los dos archivos de progreso conocidos y sus copias o temporales; no borra carpetas ni otros archivos.


Toda la interfaz usa **Pixelify Sans** desde `assets/themes/game_theme.tres`, incluidas las placas superiores, los números, los juicios y los menús. El atlas no contiene rotulación dibujada. La prueba de tipografía comprueba que los controles comparten la fuente y que sus textos tienen glifos españoles.


La cocina y todos los sprites comparten una cuadrícula de 512 × 256 ampliada ×2 con nearest. Los menús y la tipografía se componen por separado para conservar legibilidad. Las coordenadas de las dianas y del ingrediente siguen siendo lógicas y se mantienen al ampliar la ventana.
