# Capas de la cocina

`kitchen_concept.png` es un atlas de tres vistas de 1024 × 512. La tabla está vacía de manos, utensilios e ingredientes para permitir cortes reales. La sartén conserva la mano derecha que sujeta el mango; su lado izquierdo queda libre para remover.

`knife_arm.png` y `spoon_arm.png` son capas RGBA de 1254 × 1254 generadas para este prototipo a partir de la referencia visual de la cocina. Conservan sus márgenes transparentes. Los puntos de contacto, escala y colocación están en `scenes/kitchen.tscn`; `scripts/cooking_interaction.gd` las anima con el reloj de la jornada y dibuja ingredientes, rodajas y objetivos.

La interpolación de texturas es nearest. La animación queda congelada con la pausa y se reinicia al empezar una jornada. Los círculos se dibujan sobre la cuchara para conservar su legibilidad.


La versión 0.3.0 elimina las tres tiras inferiores del atlas y reconstruye encimera, frontal del fogón y mangas. `carrot.png` y `carrot_slice.png` son sprites por referencia. Sus regiones visibles se definen en la escena; el dibujo recorta el cuerpo desde la punta y lo alimenta hacia el filo sin aplastar la textura. El shader `sprite_cutout.gdshader` endurece el alfa de las texturas al renderizar, manteniendo el fundido de colores de las primitivas. Los PNG originales se conservan sin postprocesado.


En 0.4.0 se refinan los cuatro sprites por referencia con menos detalle fino y contornos más simples. Se calibra el filo sobre su borde real y la escala de cuchara para que el antebrazo continúe fuera de pantalla en las ocho posiciones. El atlas ya no contiene palabras ni cifras: se conservan placas, hojas decorativas y el icono de moneda. Toda rotulación procede del tema compartido de Pixelify Sans; no restaurar palabras pintadas en el arte.


En 0.5.0 se retiran por completo las placas de encabezado y cajas de monedas del atlas y se reconstruye el entorno detrás. No se dejan huecos de interfaz vacíos al ocultar el HUD durante la jornada. Los paneles previos y de servicio pertenecen a Godot y pueden ocultarse.


En 0.6.0 todas las capas del mundo se rasterizan en un SubViewport de 256 × 128 y se presentan ×4 con nearest. Se conservan los maestros PNG y sus pivotes; la cuadrícula se aplica después de componer los sprites y sus transformaciones, de modo que no cambie según el objeto. Nearest se fija también en el canvas del viewport y sus capas para evitar interpolación al reducir.


La revisión 0.6.1 aumenta el raster a 512 × 256 y ampliación ×2 para recuperar detalle; conserva los PNG maestros y nearest en ambos pasos. No utilizar el anterior raster de 256 × 128.
