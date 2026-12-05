# Tomate y cebolla

> Prototipo alternativo en `scenes/technique_kitchen.tscn`. El flujo activo se describe en [Jornada rítmica](RHYTHM_DESIGN.md).

Una ración contiene un tomate y una cebolla. Al cortarlos en la tabla se obtiene una ensalada. Al cocinarlos en la sartén se descubre un sofrito. El jugador elige en qué gastar su despensa y sus turnos. Las dos rondas plantean decisiones distintas. Con dos raciones, dos ensaladas pagan más que un sofrito. Con una sola ración, el sofrito aprovecha los dos turnos y paga más que la ensalada.

## En la cocina

La escena del prototipo encuadra una sola encimera en primera persona a 1024 × 512. La ilustración de Tabla del atlas aporta el fondo de la cocina. Su antigua botonera dibujada queda fuera de la zona visible. Sobre la encimera se distinguen los ingredientes enteros, la ensalada de gajos y aros y el sofrito dorado de la sartén.

El nombre de la fase, las monedas, las raciones y los turnos permiten decidir de un vistazo. Cada pulsación de una técnica prepara un plato completo y acredita su importe en el acto. El resultado presenta el nombre del plato y el cobro con una breve animación. El jugador decide cuánto tiempo mirar el plato y cuándo continuar. Los botones admiten teclado y ratón. Pausa y Ajustes conservan los controles de la cocina.

El recetario comienza con la ensalada y sus costes. Al comprar la sartén se muestra que cuesta dos turnos usarla y aparece una pista sobre aplicar calor. El primer uso en la partida revela el nombre «Sofrito», sus tres monedas y su entrada en el recetario. Puede ocurrir en la prueba o en cualquiera de las rondas.

## Recursos y avance

| Fase | Raciones iniciales | Turnos iniciales | Decisión |
|---|---:|---:|---|
| Aprendizaje | 2 | 2 | Preparar dos ensaladas. Cada una consume una ración y un turno y paga dos monedas. |
| Compra | 0 | 0 | Invertir las cuatro monedas en la sartén para abrir la prueba. |
| Prueba opcional | 1 | 2 | Preparar un plato con cualquiera de los utensilios o empezar directamente la ronda 1. |
| Ronda 1 | 2 | 2 | Preparar hasta dos ensaladas o un sofrito. Se puede pasar en cualquier momento. |
| Ronda 2 | 1 | 2 | Elegir ensalada, sofrito o terminar con la ración intacta. |
| Cierre | | | Consultar los platos y el ingreso de cada ronda y reiniciar la partida. |

Cada fase recibe las raciones y los turnos de su fila. Los sobrantes caducan al avanzar. El saldo sí se acumula, incluido el pago de la prueba opcional. En el cierre se detallan las dos rondas, incluso cuando alguna termina sin platos. La prueba tiene su propia línea si se usó. El total de las rondas suma exclusivamente los importes de esas dos rondas.

## Contrato de la escena

- La sesión valida si se puede cocinar, comprar y avanzar. Al aceptar una acción actualiza juntos la fase, los recursos, el historial y los descubrimientos correspondientes. La interfaz lee ese resultado para actualizar los botones y el recetario. El cobro ocurre una sola vez por plato preparado.
- La presentación del plato recibe uno de tres motivos visuales (ingredientes, ensalada o sofrito). Terminar o interrumpir su animación solo afecta al dibujo. Al comenzar una nueva fase jugable vuelven a verse los ingredientes enteros.
- «Modo muestra» abre una presentación con su propio reloj. Los ingredientes aparecen al inicio, la ensalada a los 1,55 s, de nuevo los ingredientes a los 4,45 s y el sofrito a los 6,25 s. A los 10 s queda visible el último plato. Se puede repetir la secuencia o volver a la partida en cualquier momento. La muestra mantiene su propio plato y su propio rótulo de cobro.
- Reiniciar devuelve la sesión al aprendizaje con cero monedas y una receta conocida. Se vacían los historiales, vuelve la imagen de ingredientes y la sartén vuelve a estar cerrada.

## Partidas de comprobación

| Recorrido después de comprar la sartén | Resultado esperado |
|---|---|
| Sartén en la prueba, dos ensaladas en la ronda 1, sofrito en la ronda 2 | Saldo 10. El resumen atribuye 4 y 3 a las rondas, total 7, y 3 a la prueba. Solo hay una entrada de sofrito. |
| Omitir la prueba, abandonar ambas rondas con todos sus recursos | Saldo 0, «Sin platos» en ambas rondas, total 0 y una sola receta conocida. |
| Omitir la prueba, preparar un sofrito en la ronda 1 | Primer descubrimiento en la ronda. Quedan una ración y cero turnos. Al avanzar, la ronda 2 empieza con una ración y dos turnos. |
| Hacer una ensalada en la prueba, una ensalada en la ronda 1 y terminar la ronda 2 vacía | El saldo final es 4 y el total de rondas es 2. La única receta conocida sigue siendo la ensalada. |
| Abrir la muestra en aprendizaje, verla completa, repetir y cerrar a mitad | Vuelven los ingredientes originales, saldo 0, dos raciones, dos turnos y una receta. El siguiente plato de la partida sigue siendo su primera ensalada. |
| Pausar después de cocinar, abrir ajustes, reanudar y terminar una partida | Se recuperan el plato y los recursos. Se puede completar y reiniciar la partida con teclado. |
