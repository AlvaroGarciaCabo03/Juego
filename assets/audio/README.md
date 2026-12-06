# La cocina despierta

Tema original de la cocina. Dura 76,8 segundos y se repite en 32 compases de 4/4 a 100 BPM. La marimba sintetizada lleva la melodía sobre cuerdas pulsadas, bajo y percusión ligera. La forma AABA desarrolla la melodía sin interrumpir los pulsos que sirven de guía en Cuchillo y Sartén.

La pista suena desde que abre el juego y continúa durante el servicio y las mejoras. Cada jornada empieza su cuenta de entrada en el siguiente pulso de la música, con una espera de hasta 0,6 s. La pausa congela la música y el reloj. El bus Music controla el volumen sin modificar el pulso. Sin salida física, las señales visuales se rigen por el reloj de juego.

El archivo `la_cocina_despierta.ogg` usa Vorbis estéreo a 44,1 kHz. La fuente genera todos los instrumentos y notas mediante síntesis. Para reproducir el archivo con Python, NumPy y FFmpeg, ejecutar desde la raíz del proyecto.

```sh
python3 scripts/tools/compose_kitchen_music.py
```

`rhythm_100.wav` y su generador antiguo se conservan como antecedente. El juego activo utiliza únicamente `la_cocina_despierta.ogg` como banda sonora. El reproductor de música no se detiene ni vuelve a cero al liquidar la jornada.
