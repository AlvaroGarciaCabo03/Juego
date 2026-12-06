# Verificación 0.4.0-visual-rhythm

Godot 4.7.2, perfiles de datos de prueba aislados. Nueve scripts terminaron con código 0 y cero fallos: gameplay_smoke, integrated_smoke, navigation_smoke, pause_smoke, quit_smoke, technique_smoke, version_reset_smoke, pan_presentation_smoke y typography_smoke.

La prueba de tipografía recorre Label/Button de cocina, pausa, ajustes y mejoras; compara la identidad de su FontFile con Pixelify Sans y comprueba los glifos españoles. Verifica los tres rótulos dinámicos de estación. El tema global también fija las ayudas emergentes. La revisión visual del atlas confirma que no quedan palabras de estación ni ceros pintados.

Las pruebas de presentación de Sartén ejercitan el radio compartido de 27 px, su borde exacto y el fallo a 28 px, la vista previa decorativa, la pulsación primaria frente a arrastre/liberación, la ventana temporal, los juicios locales, el movimiento de cuchara y la pausa. Se conservan las pruebas de economía, liquidación, mejoras y reinicio por versión.

Once capturas `visual-*.png` provienen del renderer OpenGL Compatibility de Godot sobre llvmpipe con reloj controlado y audio Dummy: inicio, zanahoria entera, cuatro y ocho cortes, transición, sartén, remover/acierto, siguiente diana, fallo, servicio y mejoras. Se revisó composición a 1024 × 512. Se calibró el pivote del cuchillo sobre el borde de su hoja, se actualizaron las regiones de los sprites y se repitió la captura después de aumentar la escala de cuchara para que la manga saliera del encuadre. No se midió latencia física de audio ni se realizó una prueba humana de dificultad/diversión.

Los sprites generados siguen siendo una propuesta visual de esta iteración, no una garantía de perfección artística. La fuente es un recurso real y toda rotulación se compone en ejecución; el arte no decide el contenido del texto.
