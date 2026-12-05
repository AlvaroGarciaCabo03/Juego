# Verificación de la versión 0.2.0-integrated-rhythm

Godot 4.7.2, perfiles de datos de prueba aislados.

Las siete pruebas terminaron con código 0 y cero fallos: gameplay_smoke, integrated_smoke, navigation_smoke, pause_smoke, quit_smoke, technique_smoke y version_reset_smoke. Después del ajuste final de la pose de cuchara y del feedback al cambiar de estación, se repitieron gameplay_smoke e integrated_smoke con el mismo resultado.

Los eventos GUI verifican corte dentro de la tabla, clic exterior ignorado, golpe temprano sin puntos, filo levantado/contacto y pausa durante el descenso. En sartén comprueban anticipación, convergencia del aro en el pulso, ocho posiciones distintas, acierto junto al borde, movimiento hasta el blanco y barrido de la cuchara. El flujo conserva servicio, cobro único, mejoras y siguiente jornada. Las regresiones de puntuación incluyen jornadas vacías, buenas y perfectas.

El reinicio prueba primera versión, misma versión sin borrado, cambio de versión, eliminación de respaldos/temporales, conservación de ajustes y archivos ajenos, fallo de limpieza y reintento.

Las cuatro capturas `integrado-*.png` provienen del renderer de Godot (OpenGL Compatibility sobre llvmpipe), con reloj controlado y controlador de audio Dummy. Se revisó composición, contacto del filo, rodaja, alineación de los círculos y superposición de la cuchara. Las capturas son de estados de prueba, no una partida manual completa. No se midió latencia de audio física en el portátil del jugador.
