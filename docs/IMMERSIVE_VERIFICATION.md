# Verificación 0.5.0-immersive-kitchen

Los paneles, rótulos, caja y controles de avance rítmico se ocultan durante COUNT_IN, KNIFE y PAN. El engranaje es el único control fijo. La entrada cuenta sobre la zanahoria y las marcas de corte convergen sobre el filo; el juicio aparece junto al ingrediente. La sartén conserva sus objetivos sobre la comida.

La transición comienza con opacidad 0,94 y termina a los 400 ms. Durante Sartén la gobierna el reloj de la música; en Servicio, donde la pista se detiene, usa un tween pausable. La primera ventana «Bien» con las mejoras al máximo empieza a los 12,405 s, después de que la cocina quede despejada a los 12,400 s. El velo no intercepta clics.

Se capturaron diez estados del renderer de Godot 4.7.2, OpenGL Compatibility sobre llvmpipe con reloj controlado y audio Dummy: inicio, cuenta, aproximación, coincidencia, contacto del cuchillo, fundido a los 12,17 s, sartén a los 12,40 s, remover, servicio y mejoras. Las capturas `inmersivo-*.png` verifican la ausencia de interfaz durante el trabajo y la retirada real de placas/monedas del fondo. La revisión no mide latencia física ni sustituye una valoración humana de la dificultad.

La verificación independiente ejecutó diez scripts con perfiles de datos aislados: gameplay, integrated, navigation, pause, quit, technique, version_reset, pan_presentation, typography e immersive. Todos terminaron con código 0 y sin errores de Godot. Las pruebas nuevas cubren paneles ausentes en las tres fases de trabajo, clic fuera del ingrediente ignorado, Espacio alternativo, puntuación, congelamiento por pausa, retorno al resumen y siguiente jornada. Se mantiene la misma partitura, puntuación, economía y reinicio del progreso al cambiar de versión.
