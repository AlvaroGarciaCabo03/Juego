# Cortar y remover al compás

La tabla y la sartén son las superficies de juego. En la tabla, el jugador ve la mano preparar el cuchillo sobre el ingrediente y decide cuándo cortar. En la sartén sigue una vuelta alrededor de la comida y pulsa cada círculo cuando su aro alcanza el borde. Las dos manos y sus utensilios se dibujan en capas móviles sobre los fondos de cocina.

## Partitura

La música sigue a 100 BPM. Tras cuatro pulsos de entrada, cada estación ocupa dieciséis pulsos, con ocho acciones en cada mitad. Los índices locales empiezan en cero.

| Estación | Comienzo de la fase | Pulsos locales de las notas | Primer golpe |
| --- | ---: | --- | ---: |
| Tabla | 2,40 s | 1, 2, 4, 6, 8, 9, 12, 14 | 3,00 s |
| Sartén | 12,00 s | 1, 3, 5, 7, 9, 11, 13, 15 | 12,60 s |

Al llegar a 21,60 s se pasa al mostrador. «Servir y cobrar» liquida una vez y abre la pantalla opaca del árbol de mejoras. El engranaje superior funciona en cocina y en el árbol.

## Tabla

La hoja espera alzada, con una separación visible entre el filo y el alimento. La guía del panel de preparación muestra hasta dos segundos de notas por adelantado. Cuando una nota llega a la línea dorada, el jugador hace clic directamente en la tabla o pulsa Espacio.

Cada pulsación sobre la tabla desencadena el descenso. El filo toca el ingrediente a los 45 ms, sostiene brevemente el contacto y vuelve a su posición elevada a los 260 ms, antes del siguiente pulso. El juicio musical usa el instante de pulsación. Un acierto desprende una pieza en el punto de contacto y la deja apoyada junto al ingrediente. La cantidad de piezas sigue el número de cortes logrados, incluidos los «Bien». Un golpe a destiempo también mueve la mano y deja el ingrediente entero en ese punto. Espacio realiza el mismo corte.

## Sartén

Al entrar en la estación aparece el primer disco sobre la comida. Los ocho centros siguen una elipse interior en un mismo sentido, con pasos de aproximadamente un octavo de vuelta. La elipse se ajusta al dibujo de la sartén para que todos los discos quepan dentro del recipiente y lejos del mango, del borde y del HUD. El disco activo permanece fijo hasta resolverse. Un aro exterior se contrae hasta igualar su radio exactamente con el pulso. Un contorno claro sobre otro oscuro mantiene visible el borde sobre los ingredientes. El aro de aproximación sirve de señal temporal y el disco central define la zona de acierto.

El jugador pulsa una vez por disco. Un acierto arrastra la cuchara en un arco corto alrededor del centro de la sartén y dibuja trazos breves junto a la punta durante el barrido. La mano y el mango siguen la punta. El gesto termina a tiempo para leer el siguiente objetivo y el aro se dibuja por encima del utensilio. El jugador puede leer la señal con la música silenciada y completar toda la estación con el botón principal del ratón.

## Contrato de entrada y puntuación

- La sesión conserva el índice global de la próxima nota pendiente, de 0 a 15, su instante mediante `note_time(index)` y su margen mediante `note_window(index)`. La geometría de cada blanco de Sartén comprende índice, centro y radio. Dibujo y detección usan esos mismos valores y la misma transformación desde la ventana a la ilustración.
- Antes de juzgar la entrada, actualizar la sesión con el reloj de reproducción que también gobierna los aros y resolver por orden las notas ya vencidas. La sesión devuelve el juicio y avanza el índice una vez al consumir la nota. La animación recibe ese resultado junto con la posición de la acción. La sesión conserva los puntos.
- Un error absoluto de hasta 75 ms vale dos puntos. Hasta 155 ms vale uno, con 20 ms adicionales por nivel de la mejora de esa estación. En Sartén el centro del puntero debe quedar dentro del disco, incluido el borde. Un clic dentro de la comida, fuera del disco pero en la ventana temporal, consume la nota como «Fallo». Los clics en la interfaz pertenecen al control pulsado.
- Una pulsación entre ventanas puede mover el utensilio y vale cero puntos. La próxima nota sigue disponible hasta que se acierte o caduque. Una nota vencida registra un fallo. Al activar teclado o puntero, procesar únicamente el evento inicial de pulsación. Mantener el botón, arrastrar, soltar o repetir el evento de teclado carece de efecto sobre el marcador.
- La pausa congela reloj, índice, animaciones y aros. La cuenta, la preparación de la mano y las señales del blanco permiten jugar con Música a cero. El juicio activa el sonido del corte o de la cuchara en cada acierto.

## Comprobaciones de la jornada

1. Observar el cuchillo elevado antes del primer corte. Hacer un clic temprano y otro centrado en la nota. Ambos mueven la mano, y aparece una sola pieza. Al mantener pulsado durante la siguiente nota, esta vence.
2. Entrar en Sartén, apuntar al primer disco y observar que su aro converge a los 12,60 s. Pulsar sobre el borde exacto en ese instante da «Perfecto». Pulsar un ingrediente fuera del disco durante la siguiente ventana da «Fallo» y un segundo clic sobre esa misma nota deja el marcador igual.
3. Con zoom entero o pantalla completa, verificar que pulsar en el disco visible y en el borde de la tabla conserva la correspondencia con el dibujo. Comprobar que el engranaje abre la pausa sin cortar ni remover.
4. Completar ambas mitades con el equipo inicial. Una jornada vacía paga 0, ocho «Bien» por estación pagan 16 y dieciséis «Perfecto» pagan 40. Ocho aciertos en una estación y cero en la otra producen cero platos. Los precios, mejoras y archivos de guardado siguen la jornada rítmica existente.
5. Servir, reabrir el árbol, comprar una mejora y comenzar otra jornada. La nueva jornada arranca en la tabla con el cuchillo alzado, el ingrediente inicial y la cuenta de cuatro pulsos.


## Pulido de estaciones (0.3.0)

Se eliminan navegación manual y rótulos inferiores del atlas. La fase decide la vista. Al cambiar, un velo cálido de opacidad máxima 0,32 cae a cero en 270 ms sobre el fondo, por debajo de herramientas, objetivos e interfaz. No intercepta clics, se pausa con la jornada y reemplaza cualquier fundido pendiente. Con movimiento ambiental desactivado su intensidad baja a 0,16. La zanahoria y las rodajas se dibujan mediante texturas por referencia, con recorte del cuerpo y salto/rotación breve sobre una sombra al cortar.
