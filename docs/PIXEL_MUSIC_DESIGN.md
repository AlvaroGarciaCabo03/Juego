# Cuadrícula de cocina y música continua

## Imagen e interacción

Una celda del mundo mide 4 × 4 píxeles en el encuadre base de 1024 × 512. La zanahoria cambia de tamaño y el cuchillo se mueve durante la jornada. Sus transformaciones se calculan antes de rasterizar el mundo completo para que los dos conserven la misma unidad de detalle en cada pose.

Sol de imagen reúne Artwork, Ambience y CookingInteraction en un SubViewport de 256 × 128 con tamaño lógico 1024 × 512 mediante size_2d_override y size_2d_override_stretch. La textura ocupa el encuadre base y usa muestreo nearest. Se conservan las coordenadas de la tabla y la sartén, los pivotes, las regiones del atlas y los centros y radios del juicio. Fondo, zanahoria, cuchillo, cuchara, comida, vapor y anillos se componen dentro del viewport. GameplayUI, UpgradeScreen y PauseMenu se componen después, con la tipografía del proyecto. StationTransition conserva su orden de superposición y su reloj de 400 ms.

Si la textura se presenta con un TextureRect, el presentador recibe los eventos bajo el HUD. Convierte la posición local al rectángulo lógico de 1024 × 512 usando el tamaño efectivo de presentación. El clic y el hover comparten esa posición y el hit-test existente de CookingInteraction. Al salir el cursor se limpia el hover. Los controles de pausa y mejoras conservan prioridad. Un SubViewportContainer también puede reenviar entrada si en la configuración elegida se comprueban las posiciones recibidas y el tamaño físico efectivo del viewport.

Conservar las referencias públicas de cocina usadas por los consumidores. Adaptar los smoke tests que buscan hijos directos si cambia su jerarquía. Verificar clics reales en zanahoria, en centro y fuera de la diana, al cambiar el tamaño de ventana y en pausa, además del atajo Espacio.

## Música y tiempo de jornada

Sol de audio se ocupa de GameAudio, el generador y el recurso musical. Componer un bucle original en 4/4 a 100 BPM con pulso reconocible, armonía, bajo y melodía. Un bucle de 64 pulsos dura 38,4 s; uno de 128 dura 76,8 s. Fijar longitud y puntos de bucle en muestras, con el primer pulso en el origen y una costura limpia. El mismo reproductor del bus Music arranca una sola vez cuando se inicia el juego y continúa en preparación, sartén, servicio, mejoras y jornadas sucesivas.

GameAudio mantiene el transporte aunque no haya jornada. En cada actualización, leer get_playback_position del reproductor. Detectar la vuelta por un retroceso mayor que medio bucle y sumar la duración real del recurso. Al tiempo acumulado añadir el tiempo desde la última mezcla y restar la latencia de salida. Limitar pequeñas fluctuaciones hacia atrás para que el tiempo audible sea monótono. Si el backend ya entrega posición acumulada, conservarla sin sumar vueltas ficticias. La pausa congela reproducción y lectura del reloj, también durante una espera previa al pulso. Al reanudar, esperar una posición de mezcla válida antes de aplicar interpolación. Silenciar Music solo cambia el bus.

start_rhythm(BPM) fija el cero local de la nueva jornada en el siguiente pulso del transporte audible, a una distancia máxima de 0,6 s. rhythm_time() devuelve cero mientras llega ese pulso y luego el tiempo transcurrido desde el ancla. El negativo existente queda reservado a reloj indisponible o jornada desactivada, porque Kitchen lo interpreta como petición del reloj alternativo. stop_rhythm() desacopla la jornada. La destrucción del autoload libera el reproductor. Sin salida física se conserva el avance por _fallback_elapsed de Kitchen, incluidos los tests que desactivan _process y avanzan el tiempo a mano.

Sol de imagen es propietario de kitchen.tscn y de las rutas a sus nodos en kitchen.gd. Sol de audio puede conservar las llamadas existentes a start_rhythm y stop_rhythm y cambiar su semántica en el autoload. Si hay que modificar _sync_clock u otro método de kitchen.gd, coordinar su integración con el propietario del archivo.

## Verificación

- Capturar preparación y sartén a 1024 × 512 durante reposo, contacto, barrido y aparición de diana. Comprobar que los 16 valores RGBA de cada bloque alineado de 4 × 4 son idénticos en la imagen de mundo. En la captura compuesta, excluir solo las regiones ocupadas por la UI de resolución completa. Revisar a tamaño real legibilidad de filos, ingrediente y señal. Pillow sirve para lectura y comparación de capturas.
- Verificar longitud del bucle en muestras, pulso, costura y audibilidad al iniciar el juego. Mantener el servicio y las mejoras abiertos y comprobar que la posición avanza. Comenzar otra jornada entre pulsos y comprobar que el primer beat local coincide con el siguiente beat musical.
- Atravesar una vuelta del recurso con la jornada activa. Verificar continuidad del tiempo local y del juicio. Pausar entre pulsos, reanudar, silenciar y restaurar volumen. Comprobar que se conserva la fase. Ejecutar también las pruebas headless de puntuación y pausa.
