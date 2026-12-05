# Cocina — prueba de jornada rítmica

Prototipo en Godot 4.7.2 y GDScript. La jornada consiste en dos minijuegos que siguen una pista original a **100 BPM**. Las mejoras se compran después de trabajar y servir.

## Jugar

1. Importa `project.godot` en Godot y pulsa **F5** para abrir `scenes/kitchen.tscn`.
2. Inicia una jornada y escucha los cuatro pulsos de entrada.
3. **Cuchillo:** pulsa **Espacio** o el botón de corte cuando las notas lleguen a la marca.
4. **Sartén:** alterna **A / D**, **← / →** o los botones izquierdo/derecho siguiendo las señales.
5. Al acabar, **Sirve y cobra**. El resultado de ambos minijuegos determina los platos y el dinero.
6. Revisa el árbol de mejoras y empieza otra jornada.

La prueba dura 21,6 segundos, con cuatro pulsos de entrada y dos mitades de 16 pulsos, de 9,6 segundos cada una. Cada mitad tiene ocho notas. Cada nota puntúa una vez. Mantener una tecla cuenta como una pulsación. Una dirección equivocada en Sartén consume esa nota.

«Perfecto» da dos puntos y «Bien» da uno. La menor puntuación de las dos estaciones determina la cantidad de platos. Una jornada sin aciertos paga cero monedas. Una jornada perfecta da cuatro platos y, sin mejoras, 40 monedas contando propinas.

## Mejoras y guardado

El árbol tiene tres ramas con dos niveles. Cada segundo nivel exige el primero.

- **Cuchillo** aumenta la ventana de acierto «Bien» para los cortes.
- **Sartén** aumenta la ventana de acierto «Bien» para los volteos.
- **Vajilla:** aumenta el ingreso por plato.

Las compras solo están disponibles después de servir y cobrar. Los ajustes se guardan en `user://settings.cfg` y el progreso rítmico en `user://rhythm_progress.json`. Cerrar a mitad del trabajo descarta esa ejecución sin cobrar y conserva el progreso anterior. Una jornada terminada pendiente de servicio se puede recuperar y cobrar una vez.

## Pausa y audio

**Esc** o **Pausa** detiene juego y música. Reanudar conserva el mismo punto de la frase. Desde Ajustes o la confirmación de salida, Esc vuelve al menú de pausa. Los ajustes incluyen tres volúmenes, pantalla completa, sincronización vertical y movimiento ambiental.

La pista usa el bus Música y los sonidos de acciones, Efectos. El reloj se obtiene del audio y compensa la latencia de salida. Sin dispositivo de audio se usa el reloj del juego y las señales visuales. Silenciar la música mantiene el pulso del juego. La pista y el sintetizador original se describen en `assets/audio/README.md`.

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
godot --headless --path . --script res://tests/navigation_smoke.gd
godot --headless --path . --script res://tests/pause_smoke.gd
godot --headless --path . --script res://tests/quit_smoke.gd
```

Cada prueba debe terminar con código 0 y sin errores de Godot. Las pruebas de interacción envían eventos GUI y de teclado; el modelo permite ensayar juicios y límites de tiempo de forma determinista.

## Referencias y alcance

El diseño activo está en `docs/RHYTHM_DESIGN.md`. `docs/GAMEPLAY_DESIGN.md` conserva la primera propuesta de pedidos y `BASES_DEL_JUEGO.md` registra las decisiones del creador. `AGENTS.md` define las skills y la coordinación entre modelos.

El prototipo alternativo de ingredientes y técnicas se puede abrir ejecutando `scenes/technique_kitchen.tscn` con **F6** desde el editor. Su diseño está en `docs/TECHNIQUE_DESIGN.md`. `index.html` conserva el antecedente web.

Los minijuegos, indicadores y árbol son capas de Godot sobre la ilustración de Tabla, Sartén y Cliente. La fuente Pixelify Sans usa la licencia OFL incluida. El juego funciona localmente con Godot.

En las capturas se ven las dos estaciones, el servicio y el árbol. [Cuchillo](docs/ritmo-cuchillo.png) · [Sartén](docs/ritmo-sarten.png) · [Servicio](docs/ritmo-cierre.png) · [Árbol de mejoras](docs/ritmo-arbol.png)
