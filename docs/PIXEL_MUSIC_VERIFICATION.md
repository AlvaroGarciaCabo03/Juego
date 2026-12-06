# Verificación 0.6.0-pixel-grid-music

Godot 4.7.2. La verificación independiente ejecutó doce smoke tests con datos aislados: gameplay, integrated, navigation, pause, quit, technique, version_reset, pan_presentation, typography, immersive, uniform_pixel y continuous_music. Todos terminaron con código 0, sin errores ni avisos de fugas.

La prueba gráfica uniform_pixel también terminó con código 0 sobre OpenGL Compatibility/llvmpipe. Compara los 524.288 píxeles de cada captura de mundo con su texel nativo de 256 × 128. Verifica clic y hover al ampliar la ventana al doble. Se repitió la captura con el código final, sin modificar imágenes en Python. El engranaje se oculta exclusivamente en estas capturas de medición; la interfaz conserva su capa legible y la pausa permanece disponible en el juego.

| Pose | Captura | Celdas 4 × 4 no uniformes / total |
| --- | --- | --- |
| cuchillo | 1024 × 512 | 0 / 32768 |
| corte | 1024 × 512 | 0 / 32768 |
| sarten | 1024 × 512 | 0 / 32768 |
| remover | 1024 × 512 | 0 / 32768 |

El archivo musical activo es Vorbis estéreo a 44,1 kHz, 3.386.880 muestras (76,8 segundos), 128 pulsos / 32 compases a 100 BPM. Análisis del archivo decodificado: pico 0,56296, RMS −23,54 dBFS, cero pulsos silenciosos y salto máximo entre muestras de cierre/apertura 0,00515. La mezcla original ronda −21,2 LUFS integrados y −4,8 dBTP. El código de composición se conserva en scripts/tools/compose_kitchen_music.py.

continuous_music_smoke utiliza el AudioStreamPlayer y el decodificador reales con controlador Dummy. Comprueba reproducción en inicio, trabajo, servicio, mejoras, segunda jornada, pausa, silencio y cruce del final del bucle. La jornada toma el próximo pulso sin reiniciar la pista. Los tests normales sin salida física conservan el reloj alternativo. No hay dispositivo físico de sonido en este entorno; no se midió la latencia del portátil del jugador.
