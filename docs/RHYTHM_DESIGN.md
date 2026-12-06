# Jornada rítmica

El creador pide una jornada dividida en dos turnos iguales de cuchillo y sartén, dos minijuegos sincronizados a la música, un servicio cuyo valor dependa de la ejecución y un árbol de mejoras que se abra después del cobro. La duración, los patrones y los precios siguientes son decisiones de diseño para probar esta iteración.

## Una jornada en 21,6 segundos

La Tabla presenta «Empezar jornada» y los controles de ambas estaciones. Una cuenta musical de cuatro pulsos da tiempo a colocar las manos. Después se juegan 9,6 segundos en Tabla y 9,6 en Sartén. El cambio de estación es automático. Al terminar la jornada, el juego pasa a Cliente mientras la música continúa y espera la orden «Servir y cobrar». Tras entregar y cobrar, el jugador entra en la pantalla independiente del árbol: allí puede leer el resultado, gastar sus monedas o empezar otra jornada.

La música está en 4/4 a 100 pulsos por minuto. Cada pulso dura 0,60 segundos. En esta tabla el pulso cero es el ancla local de la jornada, situada en el siguiente pulso de la pista continua. La pista no se reinicia.

| Fase | Pulsos absolutos | Tiempo local de jornada | Control |
|---|---|---|---|
| Cuenta | 0 a 3 | 0 a 2,4 s | Observar los cuatro pulsos |
| Tabla | 4 a 19 | 2,4 a 12,0 s | Espacio o clic en la tabla |
| Sartén | 20 a 35 | 12,0 a 21,6 s | Clic en círculos sobre la comida al cerrarse su aro |
| Servicio | Desde 36 | Desde 21,6 s | Servir y cobrar en Cliente |

**Cuchillo.** Ocho marcas llegan al punto de corte en los pulsos locales 1, 2, 4, 6, 8, 9, 12 y 14. Los dos pares consecutivos y los silencios forman una frase que el jugador puede aprender. La próxima marca debe ser visible con antelación.

**Sartén.** Las ocho notas aparecen en los pulsos locales 1, 3, 5, 7, 9, 11, 13 y 15. Los círculos numerados recorren una elipse alrededor de la comida. Hay que apuntar a cada disco y pulsarlo cuando el aro se cierre; la cuchara acompaña el gesto de remover. El primer blanco llega 600 ms después del cambio de estación. La pista mantiene el pulso y puede cambiar de instrumentación al entrar en Sartén.

## Juicio musical

Cada nota se resuelve una vez. Una pulsación a 75 ms o menos del instante objetivo da «Perfecto» y suma dos puntos. Hasta 155 ms da «Bien» y suma uno. Al pasar la ventana se registra un fallo. En Sartén, pulsar la comida fuera del disco dentro de la ventana también consume esa nota como fallo. Una entrada entre notas se ignora y mantener una tecla pulsada cuenta como una sola acción. Todos los tiempos se miden antes y después del objetivo.

El historial de aciertos de cada estación se conserva hasta el servicio. Las etiquetas y las marcas permiten jugar con el volumen de Música a cero. La pausa congela pista, notas y ventanas. Al reanudar, el primer pulso sigue donde estaba.

## Platos y caja

Cada fase ofrece dieciséis puntos posibles. La cantidad de raciones está limitada por la estación que produjo menos puntos. Se toma el menor de ambos totales, se divide entre cuatro y se redondea hacia arriba. Cada plato vale ocho monedas. Si se sirve algún plato, cada pareja de notas perfectas entre las dos estaciones añade una moneda de propina.

| Ejecución | Puntos Tabla / Sartén | Platos | Cobro con vajilla inicial |
|---|---|---:|---:|
| Jornada sin aciertos | 0 / 0 | 0 | 0 |
| Ocho notas buenas en cada turno | 8 / 8 | 2 | 16 |
| Todas las notas perfectas en los dos turnos | 16 / 16 | 4 | 40, incluidas 8 de propina |

Cliente presenta lo producido en las dos estaciones y el importe. «Servir y cobrar» registra el resultado completo una sola vez. Incluso una jornada de cero platos se puede cerrar y repetir. El saldo anterior se mantiene.

## Árbol de mejoras

Después de liquidar aparecen tres ramas, cada una con dos nodos sucesivos. La interfaz muestra el coste y el efecto del siguiente nodo, su requisito si está bloqueado y las mejoras ya adquiridas. La segunda compra exige la primera de la misma rama. Los cambios se aplican a la siguiente jornada.

| Rama | Nivel 1 | Nivel 2 | Efecto acumulado |
|---|---:|---:|---|
| Cuchillo | 12 monedas | 28 monedas | La ventana «Bien» de Tabla pasa de 155 a 175 y 195 ms. |
| Sartén | 12 monedas | 28 monedas | La ventana «Bien» de Sartén pasa de 155 a 175 y 195 ms. |
| Vajilla | 18 monedas | 36 monedas | El precio por plato pasa de 8 a 10 y 12 monedas. |

## Contrato de implementación

- **Estados.** Preparación inicial, cuenta, Tabla, Sartén, pendiente de servir y resultado liquidado. La participación en los dos turnos, la liquidación y las compras se validan en el modelo. Un cambio visual de estación nunca adelanta una fase.
- **Reloj.** La música empieza al abrir el juego y continúa en servicio y mejoras. La sesión llama a `GameAudio.start_rhythm(100)` al iniciar para anclar su reloj al próximo pulso, y a `stop_rhythm()` al terminar para desacoplarlo sin detener la música. `rhythm_time()` entrega segundos de reproducción compensados por latencia. En ausencia de dispositivo devuelve un valor negativo y la sesión acumula delta pausable. El volumen cero mantiene el reloj. El instante consultado al dibujar y al pulsar pertenece a la misma línea temporal monotónica.
- **Entrada.** El modelo recibe un corte o la posición del clic sobre la sartén y juzga el instante actual contra la próxima nota pendiente. Cuando se saltan varios fotogramas, caducan todas las notas vencidas. La interfaz consulta fase, tiempo, próximas notas y último juicio. Los efectos de sonido reciben el resultado del modelo.
- **Persistencia.** Un archivo de progreso propio conserva saldo, niveles y resultados de esta prueba. El prototipo de pedidos anterior conserva su archivo independiente. Un servicio pendiente y uno liquidado se distinguen al restaurar la partida. Saldo y liquidación se escriben conjuntamente, igual que coste y nivel en una compra.

## Criterios para la prueba

1. Dejar correr una jornada completa cambia automáticamente a Sartén en 12,0 s y a Cliente en 21,6 s. Antes del cobro, la compra se rechaza desde cualquier estación.
2. Golpear centrado, a 120 ms y fuera de la ventana produce tres resultados diferenciados. Dos entradas para una nota suman como máximo dos puntos. Mantener pulsado o fallar el blanco no consigue aciertos adicionales.
3. La primera nota de cada fase se puede anticipar. Las marcas cruzan el objetivo cuando suenan los pulsos correspondientes, incluso con Música silenciada. Una pausa larga permite continuar desde el mismo punto.
4. Una jornada vacía, una con todo «Bien» y una perfecta pagan respectivamente 0, 16 y 40 monedas con el equipo inicial. Al reabrir el juego después de cobrar, ese cobro ya figura liquidado.
5. Se puede cerrar una jornada, invertir en una rama y volver a jugar con una mejora efectiva. Un golpe a 170 ms entra en la ventana «Bien» únicamente en la estación con el primer nivel comprado. Con una mejora de vajilla, dos platos y cero propina pagan 20 monedas.


## Pantalla entre jornadas

Después de un servicio liquidado, el árbol ocupa una escena de interfaz independiente con fondo opaco, sin el cliente, el arte de cocina, las pestañas de estaciones ni el HUD rítmico. La sesión de partida permanece viva para conservar saldo y equipo. El resumen distingue los ingresos de la jornada del saldo disponible. Cada rama conecta sus niveles I y II y muestra coste, efecto y estado de compra.

La restauración de una partida en RESULT abre directamente el árbol; una partida en SERVICE mantiene la entrega pendiente en el mostrador. Comprar refresca saldo y estados sin salir de la pantalla ni repetir el cobro. «Siguiente jornada» inicia COUNT_IN y devuelve la vista a la cocina. El engranaje superior y Esc permiten pausar en ambas pantallas.


La composición, manos animadas y geometría de los círculos se detallan en `INTEGRATED_RHYTHM_DESIGN.md`.


La cuadrícula de imagen compartida y el transporte musical continuo se detallan en `PIXEL_MUSIC_DESIGN.md`.
