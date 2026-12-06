# Lectura de la sartén y de las herramientas

La cuchara recorre ocho posiciones en sentido horario. Para que cada clic se sienta como una cucharada, dos o tres trozos de comida acompañan al cuenco durante el barrido de 0,23 s. El movimiento parte del punto de contacto y sigue la tangente de la sartén. Un fallo deja la comida quieta. La animación usa el tiempo de la sesión para congelarse al pausar.

## Qué ve quien juega

- La diana activa tiene 27 px de radio a la resolución lógica del juego. El relleno oscuro sostiene el número crema. El borde dorado señala la ventana de acierto y el aro exterior converge sobre el disco en el instante musical. El radio de interacción coincide con el del disco.
- Un punto tenue de 9–12 px y un tramo corto de la elipse anticipan el siguiente destino. El arco pasa detrás del disco. Solo la diana activa lleva número y recibe clics. La octava cierra el recorrido sin dibujar una novena.
- Al resolver una nota aparece «Perfecto», «Bien» o «Fallo» durante 0,30 s, por fuera del recorrido y cerca de la diana resuelta. Un breve destello y el barrido de comida acompañan los aciertos. El texto comunica el resultado también en escala de grises.
- En el HUD, ocho marcas muestran las notas resueltas de la estación. El pulso de 100 BPM tiene un indicador independiente porque en la sartén pasan dos pulsos entre notas. El HUD deja libre la sartén y se lee de un vistazo.
- El tiempo audible de la sesión gobierna indicaciones, juicios y animación. Se mantienen los ocho tiempos existentes, las ventanas base de 75 y 155 ms, las mejoras y el cálculo de platos y cobro.

## Arte y rotulación

La zanahoria entera y la rodaja comparten pulpa, piel y dirección de luz. La cara cortada enseña un núcleo distinguible a tamaño de juego. El cuchillo toca la tabla con el filo y la cuchara llega a cada diana con el centro del cuenco. Revisar los pivotes después de recortar cada textura. En una secuencia, todos los fotogramas comparten lienzo, escala de píxel y pivote para evitar saltos. Comprobar las siluetas a la resolución de juego, con filtrado nearest y sobre su fondo definitivo.

Todo el texto visible se compone en ejecución con Pixelify Sans, incluidos números, estaciones, pausa y resultados. Las texturas de fondo y los paneles dejan libre el espacio de las letras. Comprobar una jornada entera, la pausa y las mejoras para detectar glifos duplicados u ocultos por los cambios de estación.
