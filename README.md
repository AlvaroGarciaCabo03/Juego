# Cocina — ingredientes y técnicas (Godot)

Prototipo **nativo de Godot 4.7.2**, en español y en una sola vista. La idea activa es comprobar cómo los mismos ingredientes —tomate y cebolla— producen platos diferentes al cambiar de técnica. No se ejecuta ningún HTML dentro de Godot.

## Abrir y jugar

Abre `project.godot` en Godot y pulsa **F5**. La escena principal es `scenes/technique_kitchen.tscn`.

1. Prepara dos ensaladas en la **Tabla**. Cada una usa una ración y un turno, y se vende por dos monedas.
2. Compra la **Sartén** por cuatro monedas.
3. Puedes probarla con una ración de ensayo o pasar directamente a las rondas. Su resultado permanece oculto hasta usarla.
4. Cada ronda muestra raciones y turnos. Elige una técnica y avanza cuando quieras, incluso con recursos sobrantes.
5. Al terminar puedes consultar tus platos y cobros por ronda y **Reiniciar partida**.

Una ración contiene tomate y cebolla. La primera ronda tiene dos raciones y dos turnos; la segunda, una ración y dos turnos. No hay reloj ni pulsaciones rítmicas. Preparar un plato es una acción completa. Las animaciones son únicamente visuales y no consumen recursos.

El recetario comienza con una receta y añade la segunda solo al descubrirla. **Modo muestra** es una secuencia manual de diez segundos, independiente de la partida. Se puede repetir o cerrar sin alterar ingredientes, monedas ni recetas conocidas. Contiene los dos resultados, así que conviene usarlo después de probar o para grabarlo.

## Pausa y ajustes

**Esc** o **Pausa** abre Reanudar, Ajustes y Salir con confirmación. La pausa detiene las animaciones y la muestra. Tab, flechas y Enter/Espacio permiten manejar los menús. Los ajustes de volumen, pantalla y movimiento ambiental conservan su funcionamiento.

La sesión de esta prueba se reinicia al abrir el juego o pulsar Reiniciar. No modifica los archivos guardados de las anteriores jornadas de cocina o ritmo. `index.html` y las antiguas escenas se conservan como antecedentes y no son la entrada del juego.

## Desarrollo y comprobaciones

```sh
godot --headless --path . --editor --import
godot --path .
```

En Cloud, si hacen falta rutas escribibles:

```sh
mkdir -p /workspace/.juego-runtime/{cache,data,config}
export XDG_CACHE_HOME=/workspace/.juego-runtime/cache
export XDG_DATA_HOME=/workspace/.juego-runtime/data
export XDG_CONFIG_HOME=/workspace/.juego-runtime/config
cd /workspace/Juego
```

Prueba del flujo nativo, con datos de ajustes aislados:

```sh
XDG_DATA_HOME=/tmp/juego-technique-tests godot --headless --path . --script res://tests/technique_smoke.gd
```

Los smoke anteriores de navegación, pausa, salida y ritmo siguen en `tests/` como regresiones de sus escenas. Para ejecutar la nueva experiencia se usa la nueva prueba, no el HTML.

## Estructura

- `scripts/technique_session.gd`: fases, recetas, recursos y resumen.
- `scripts/technique_kitchen.gd` y `scripts/technique_ui.gd`: integración e interfaz.
- `scripts/technique_plate.gd`: ingredientes y dos platos dibujados por Godot, aparición y celebración.
- `scenes/technique_kitchen.tscn`: vista única y menús existentes.
- `docs/TECHNIQUE_DESIGN.md`: contrato de esta versión y comprobaciones.
- `AGENTS.md`: skills y coordinación de modelos.

Se reutilizan la paleta cálida, Pixelify Sans (licencia OFL incluida) y la pausa del juego. No hay clientes, mapas ni árbol de mejoras en el flujo actual. La presentación está hecha con nodos, dibujo y código nativo de Godot, sin navegador incrustado ni dependencias nuevas.

Captura de la escena nativa: [Inicio](docs/tecnicas-inicio.png).
