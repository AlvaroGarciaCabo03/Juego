# Capas de la cocina

`kitchen_concept.png` es un atlas de tres vistas de 1024 × 512. La tabla está vacía de manos, utensilios e ingredientes para permitir cortes reales. La sartén conserva la mano derecha que sujeta el mango; su lado izquierdo queda libre para remover.

`knife_arm.png` y `spoon_arm.png` son capas RGBA de 1254 × 1254 generadas para este prototipo a partir de la referencia visual de la cocina. Conservan sus márgenes transparentes. Los puntos de contacto, escala y colocación están en `scenes/kitchen.tscn`; `scripts/cooking_interaction.gd` las anima con el reloj de la jornada y dibuja ingredientes, rodajas y objetivos.

La interpolación de texturas es nearest. La animación queda congelada con la pausa y se reinicia al empezar una jornada. Los círculos se dibujan sobre la cuchara para conservar su legibilidad.
