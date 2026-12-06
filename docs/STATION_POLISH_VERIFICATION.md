# Verificación 0.3.0-station-polish

Godot 4.7.2. Los siete scripts existentes (gameplay, integrated, navigation, pause, quit, technique y version_reset) terminaron con código 0 y cero fallos, usando perfiles aislados. La prueba de estaciones comprueba que los antiguos botones inferiores no existen ni responden; la vista automática cambia a Sartén y Servicio; repetir una vista no reinicia el tween; la pausa congela la transición; la primera diana acepta clics; la siguiente jornada vuelve a Tabla. La prueba integrada exige las texturas nuevas y conserva las comprobaciones de corte, aro, cuchara y pausa.

Se capturaron nueve estados con el renderer OpenGL Compatibility de Godot sobre llvmpipe y audio Dummy: inicio, zanahoria entera, cuatro y ocho cortes, transición, sartén, remover, servicio y mejoras. Se revisó la ausencia de tiras inferiores en las tres ilustraciones, la legibilidad del ingrediente y las rodajas, sus bordes transparentes y la composición de las manos. Tras aumentar la escala del cuchillo a 0,45 para esconder el borde del lienzo del antebrazo, se repitió la captura completa. No se midió latencia de audio física.

La versión cambia a 0.3.0-station-polish, por lo que reinicia el progreso una vez y conserva ajustes. Las pruebas de reinicio también pasaron. Las skills nuevas y sus revisiones/licencias se registran en `.agents/skills/SOURCES.md`.
