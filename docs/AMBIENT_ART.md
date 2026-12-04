# Ambiente: primera pasada

## Brief

Mantener la cocina aprobada. Añadir movimiento de reposo suave, con la atención en la sartén. No introducir interacciones nuevas ni animar todavía las manos o el cliente.

## Decisiones

- Lienzo: 1024 × 512 por estación, misma composición que el prototipo.
- Detalles nuevos: dos tonos cálidos translúcidos, crema `#ebdbb8` para vapor y dorado `#fad694` para polvo. No se repinta ni reduce la paleta del fondo aprobado.
- Movimiento en poses de 125 ms (8 fps), posiciones enteras; bucle maestro de 24 s, vapor de 4 s y polvo de 12 s.
- Tres volutas escalonadas en la sartén; cuatro motas pequeñas por pantalla. Nada invade los recuadros inferiores.
- Farol y llama: cambios locales de brillo, amplitud pequeña, sin destellos de pantalla completa.
- La animación se dibuja en Godot. Las referencias de Pixel Art Studio se usan para clusters, paleta y timing; no se ejecutan sus herramientas Python para editar el bitmap.

## Skills revisadas

- [Pixel Art Studio](https://github.com/Gamezxz/pixel-art-studio): instalada en `.agents/skills/pixel-art-studio`, licencia MIT, referencias de animación, patrones, paletas y validación.
- [pixelcore](https://github.com/xikhar/pixelcore): revisada; propone sustituir el arte por escenas procedurales en WebGL2. No se instala porque el proyecto conserva las ilustraciones y usa Godot.
- [SpriteCook skills](https://github.com/SpriteCook/skills): consultada durante la búsqueda; se elige una solución local para este trabajo.
- `2d-essentials`, `gdscript-patterns`, `scene-organization`, `godot-testing` y la nueva `shader-basics` de GodotPrompter.

## Revisión visual

Primera pasada: imágenes renderizadas por Godot con OpenGL Compatibility. Vapor legible, pequeñas motas, composición conservada. Segunda pasada: ajustar frecuencias para cerrar el bucle maestro sin salto y grabar dos ciclos de vapor.

La prueba de navegación sigue enviando seis clics GUI. La comprobación de renderizado de las tres estaciones detectó movimiento y cero píxeles cambiados en la zona inferior de navegación entre muestras separadas por un segundo. Esta comprobación es evidencia visual puntual, no una prueba permanente que dependa de colores exactos.

## Limitaciones

El arte de las manos y el cliente sigue siendo una ilustración fija. La receta y los efectos no responden aún a cocinar o servir; el movimiento es ambiental. El fondo no está separado en capas de sprites editables.


## Segunda pasada: mayor definición

Tras la revisión del creador se refina el atlas con generación de imagen guiada por la ilustración aprobada. Se pide conservar composición, colores y botones, y simplificar texturas ambiguas en grupos de píxeles con contornos más claros. El resultado sigue siendo arte generado, no sprites dibujados píxel a píxel a mano.

- Se retira el humo fijo de la ilustración de la sartén.
- Se elimina por completo el desplazamiento UV que deformaba píxeles del fondo.
- El vapor se construye con cuatro siluetas de clusters conectados en una retícula de 2 px; el movimiento se hace sobre esa misma retícula.
- La iluminación usa pasos de intensidad discretos y regiones más ajustadas a los faroles.
- Ventana inicial de 1024 × 512 y escalado entero de viewport. Las ventanas más grandes pueden tener bandas para conservar el tamaño uniforme de los píxeles.

Esta pasada mejora la definición y separa el vapor; no convierte todavía cada utensilio, mano o personaje en un sprite independiente. Ese desglose sigue pendiente para futuras animaciones de acciones.
