> Diseño histórico de la primera versión. El ciclo vigente se describe en [RHYTHM_DESIGN.md](RHYTHM_DESIGN.md): jornada rítmica y mejoras al terminar.

# Primera jornada de cocina

El encargo de construir el juego deja al equipo las siguientes decisiones de esta iteración. El punto de partida aprobado por el creador es la cocina en primera persona con las tres vistas de Tabla, Sartén y Cliente.

## Primer pedido

Al empezar, la Tabla indica «Hay alguien en el mostrador. Ve a Cliente». El cliente ofrece verduras salteadas por 12 monedas. Al aceptar, el jugador vuelve a Tabla y pulsa «Cortar» cuatro veces. Cada pulsación actualiza los cortes completados. El último corte indica «Lleva las verduras a la sartén».

En Sartén, «Empezar a cocinar» inicia ocho segundos de cocción. Una barra avisa cuándo conviene dar la vuelta. Entre el 35 % y el 80 %, el botón «Dar la vuelta» permite ganar tres monedas de propina. La ventana se cierra con el tiempo, aunque el jugador visite otra estación. El plato listo espera al jugador. El cliente paga al pulsar «Servir». El cobro muestra el importe y deja disponible la siguiente oferta.

La cocina admite un pedido a la vez. Aceptar, cortar, iniciar la cocción y servir requieren una acción del jugador en la estación correspondiente. Consultar otra vista conserva por completo el pedido. La pausa detiene el reloj. El plato se puede entregar por su precio base aunque el jugador haya dejado pasar la oportunidad de darle la vuelta.

## Recetas y ritmo

| Receta | Disponible al completar | Unidades de corte | Segundos de cocción base | Precio | Propina |
|---|---:|---:|---:|---:|---:|
| Verduras salteadas | 0 pedidos | 4 | 8 | 12 | 3 |
| Setas al ajillo | 4 pedidos | 6 | 10 | 20 | 5 |
| Arroz de la huerta | 12 pedidos | 8 | 12 | 32 | 8 |

El pedido inmediatamente posterior al desbloqueo presenta la nueva receta. Después se alternan las recetas disponibles en orden. Por ejemplo, con cuatro entregas se ofrecen setas, con cinco verduras y con seis setas. Con doce entregas se ofrece arroz, con trece verduras y con catorce setas. El jugador puede ver cuántos servicios le faltan para el próximo desbloqueo.

La primera compra llega tras dos servicios, incluso si ambos se cobran al precio base. El objetivo de la jornada son 24 platos. Al completarlo, se reconoce el hito y se sigue atendiendo con el mismo saldo y equipo. El objetivo de ritmo es una primera sesión de unos diez minutos, contando lectura, desplazamientos por las pestañas y decisiones de compra. El ritmo real depende del jugador.

## Mejoras en el mostrador

Las mejoras se compran en Cliente entre dos pedidos. Así se puede comparar la inversión antes de aceptar la próxima oferta y se mantienen estables el tiempo y el precio durante cada pedido.

| Equipo | Coste del primer nivel | Coste del segundo nivel | Efecto |
|---|---:|---:|---|
| Cuchillo | 24 | 78 | Cada pulsación corta 1, 2 o 3 unidades según el nivel. El progreso se limita al total de la receta. |
| Sartén | 36 | 100 | La cocción dura el 100 %, 85 % o 70 % del tiempo base. |
| Vajilla | 48 | 130 | Suma 0, 4 u 8 monedas al precio de cada servicio. La propina se añade aparte. |

Cada compra presenta su coste y el efecto inmediato. Por ejemplo, «Cuchillo · 24 monedas · 1 → 2 cortes». El saldo insuficiente y el nivel máximo se distinguen en texto. La tienda ocupa un panel del mostrador y las tres pestañas siguen siendo los destinos del juego.

## Estado y persistencia

Un modelo de partida conserva fase, receta, unidades cortadas, segundos de cocción transcurridos, vuelta lograda, saldo, servicios y niveles de equipo. La oferta siguiente se obtiene de los servicios completados. Los controles consultan este modelo para mostrar la acción que corresponde en cada estación. Las acciones válidas notifican cambios a la interfaz. El reloj avanza con el tiempo de juego del nodo pausable.

| Fase actual | Acción válida | Resultado |
|---|---|---|
| Oferta | Aceptar en Cliente | Preparación iniciada |
| En preparación | Cortar en Tabla | Aumenta el contador. Al completar la receta, pasa a preparado |
| Preparado | Iniciar en Sartén | Empieza el reloj |
| En cocción | Voltear en Sartén dentro de la ventana | Registra una propina por pedido |
| En cocción | Alcanzar el tiempo de la receta | Plato listo |
| Listo | Servir en Cliente | Cobra, incrementa los servicios y calcula la siguiente oferta en una sola operación |
| Oferta | Comprar equipo en Cliente | Descuenta el coste y aumenta un nivel en una sola operación |

La persistencia usa un archivo JSON versionado dentro de `user://`. Se guarda tras las acciones que cambian la partida, durante la cocción mediante puntos de control y al pausar o salir. La escritura temporal y una copia válida anterior permiten recuperar una interrupción. Los ajustes del jugador conservan su propio archivo. Al regresar se reanuda el pedido con el avance guardado.

## Comprobaciones de aceptación

1. Desde una partida nueva, completar el primer servicio con ratón cobra 12 monedas y suma una entrega. Repetir con teclado y una vuelta acertada cobra 15 más.
2. Cambiar de estación a mitad de los cortes conserva el contador. Al volver a la sartén después de cumplirse el tiempo, el plato está listo. El tiempo en pausa se conserva al reanudar.
3. Pulsar dos veces «Dar la vuelta» concede una sola propina. Una segunda activación de «Servir» nunca vuelve a cobrar el plato anterior.
4. Dos platos básicos permiten comprar el primer cuchillo por 24 monedas. La siguiente ración de verduras se corta en dos pulsaciones. Un saldo de 23 impide la compra. Comprar la sartén reduce la siguiente cocción de verduras a 6,8 segundos.
5. El servicio cuarto desbloquea las setas y el duodécimo desbloquea el arroz. El jugador puede aceptar otro pedido al completar la jornada.
6. Cerrar y abrir a mitad de un pedido conserva la receta, los cortes o la cocción, el saldo y el equipo. Cerrar después de servir y volver a abrir conserva exactamente un cobro.
7. El menú de pausa sigue siendo accesible desde cada estación, el foco de teclado permite operar cada acción visible y los botones de navegación del arte siguen recibiendo clics.
