# Música de la prueba rítmica

`rhythm_100.wav` es una composición original sintetizada para este proyecto: 100 BPM, compás 4/4, 48 pulsos, PCM mono de 16 bits a 22050 Hz. Los cuatro primeros pulsos sirven de cuenta de entrada; después entran bajo y melodía sobre el mismo pulso. La jornada usa los primeros 36 pulsos y detiene la pista al terminar.

No utiliza samples, grabaciones ni melodías descargadas. El código reproducible está en `scripts/tools/make_rhythm_track.gd`:

```sh
godot --headless --path . --script res://scripts/tools/make_rhythm_track.gd
```

La música usa el bus Music. GameAudio ofrece el tiempo de reproducción compensado con la latencia de salida para sincronizar las notas; sin dispositivo de audio, el juego usa su reloj de simulación. Silenciar el volumen no cambia el ritmo.
