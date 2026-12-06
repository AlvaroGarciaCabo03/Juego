extends SceneTree

const Session := preload("res://scripts/game_session.gd")
const AudioController := preload("res://scripts/game_audio.gd")
const LOOP_SECONDS: float = 128.0 * Session.BEAT_SECONDS
var failures: int = 0


func _initialize() -> void:
	call_deferred("run")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func run() -> void:
	var audio: AudioController = root.get_node("GameAudio")
	var player: AudioStreamPlayer = audio.get_node("RhythmMusic")
	var virtual_audio: bool = AudioServer.get_driver_name() == "Dummy" or DisplayServer.get_name() == "headless"
	if virtual_audio:
		check(not player.playing, "El arranque sin dispositivo debe usar el reloj simulado")
		# Exercise the real playback and mix thread through Dummy.
		audio._start_music()
	var track: AudioStreamOggVorbis = player.stream as AudioStreamOggVorbis
	check(track != null, "Debe cargar la pista de cocina en Vorbis")
	if track == null:
		quit(1)
		return
	check(track.loop and track.loop_offset == 0.0, "La pista debe repetir desde su primer pulso")
	check(track.beat_count == 128 and track.bar_beats == 4 and track.bpm == Session.BPM,
		"La pista debe tener 32 compases de 4 pulsos a 100 BPM")
	check(is_equal_approx(track.get_length(), LOOP_SECONDS), "El bucle debe durar 76,8 segundos")
	check(player.bus == &"Music" and player.playing, "La música debe sonar desde el arranque")

	check(is_equal_approx(AudioController.stream_progress(76.79, 0.01, LOOP_SECONDS), 0.02),
		"El reloj debe sumar el tiempo que cruza la costura")
	check(is_equal_approx(AudioController.stream_progress(76.79, 76.81, LOOP_SECONDS), 0.02),
		"El reloj debe admitir una posición acumulada")
	check(is_equal_approx(AudioController.stream_progress(71.11, 71.10, LOOP_SECONDS), -0.01),
		"El reloj debe distinguir el desfase de mezcla de una vuelta completa")
	check(is_equal_approx(AudioController.next_beat_time(76.73), LOOP_SECONDS),
		"El próximo pulso puede estar al comienzo del bucle")
	var boundary: float = 7.0 * Session.BEAT_SECONDS
	check(is_equal_approx(AudioController.next_beat_time(boundary) - boundary, Session.BEAT_SECONDS),
		"Al empezar justo en un pulso el ancla debe pasar al siguiente")

	var kitchen: Control = load("res://scenes/kitchen.tscn").instantiate()
	var session: Session = kitchen.get_node("GameSession")
	var save_path: String = "user://continuous_music_smoke_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	session.save_path = save_path
	root.add_child(kitchen)
	await process_frame
	var start_position: float = player.get_playback_position()
	await create_timer(0.25).timeout
	var idle_position: float = player.get_playback_position()
	check(idle_position > start_position, "La música debe avanzar en espera")
	check(session.start_shift(), "La primera jornada debe comenzar")
	kitchen.set_process(false)
	check_anchor(audio)
	check(player.get_playback_position() >= idle_position, "Empezar no debe reiniciar la pista")
	session.advance_to(Session.COUNT_BEATS * Session.BEAT_SECONDS)
	check(session.phase == Session.Phase.KNIFE and player.playing, "Cuchillo debe mantener la pista")
	session.advance_to(Session.PAN_BEAT * Session.BEAT_SECONDS)
	check(session.phase == Session.Phase.PAN and player.playing, "Sartén debe mantener la pista")
	session.advance_to(Session.END_BEAT * Session.BEAT_SECONDS)
	check(session.phase == Session.Phase.SERVICE and audio.rhythm_time() == -1.0,
		"El servicio debe desacoplar el reloj")
	await check_advances(player, "servicio")
	check(session.settle_shift() and session.phase == Session.Phase.RESULT, "Debe abrir las mejoras")
	await check_advances(player, "mejoras")
	var result_position: float = player.get_playback_position()
	check(session.start_shift(), "La siguiente jornada debe comenzar")
	kitchen.set_process(false)
	check_anchor(audio)
	check(player.get_playback_position() >= result_position, "La siguiente jornada debe conservar la frase")

	var bus: int = AudioServer.get_bus_index(&"Music")
	var previous_mute: bool = AudioServer.is_bus_mute(bus)
	AudioServer.set_bus_mute(bus, true)
	var before_mute: float = audio._audible_music_time
	var anchor: float = audio._rhythm_anchor
	await check_advances(player, "música silenciada")
	check(audio._audible_music_time > before_mute and audio._rhythm_anchor == anchor,
		"Silenciar el bus debe conservar el reloj y su ancla")
	AudioServer.set_bus_mute(bus, previous_mute)

	paused = true
	await create_timer(0.10).timeout
	var held_position: float = player.get_playback_position()
	var held_time: float = audio._audible_music_time
	await create_timer(0.20).timeout
	check(is_equal_approx(player.get_playback_position(), held_position), "La pausa debe congelar la pista")
	check(audio._audible_music_time == held_time, "La pausa debe congelar el reloj")
	paused = false
	await check_advances(player, "reanudación")
	check(audio._rhythm_anchor == anchor, "Reanudar debe conservar el ancla")

	# Jump close to the end solely to exercise the real decoder's wrap promptly.
	player.seek(LOOP_SECONDS - 0.38)
	await create_timer(0.12).timeout
	check(player.get_playback_position() > LOOP_SECONDS - 0.5, "La pista debe reproducir el final del bucle")
	audio.start_rhythm(Session.BPM)
	check_anchor(audio)
	var before_wrap: float = audio._audible_music_time
	await create_timer(0.55).timeout
	var wrap_progress: float = audio._audible_music_time - before_wrap
	check(player.playing and wrap_progress > 0.35 and wrap_progress < 0.75,
		"El reloj debe seguir avanzando al repetir la pista")
	if virtual_audio:
		check(audio.rhythm_time() == -1.0, "Sin salida física la cocina usa el reloj simulado")
	else:
		check(audio.rhythm_time() > 0.0, "El reloj local debe avanzar después del pulso anclado")
	kitchen.queue_free()
	await process_frame
	await check_advances(player, "cierre de la cocina")
	check(audio.rhythm_time() == -1.0, "Liberar la cocina debe desacoplar el reloj")
	for suffix: String in ["", ".bak", ".tmp", ".bak.tmp"]:
		if FileAccess.file_exists(save_path + suffix):
			DirAccess.remove_absolute(save_path + suffix)
	# Stream stops are finalized by the mixer on a subsequent frame.
	player.stop()
	await create_timer(0.10).timeout
	print("Música continua, pausas, bucle y anclas. Fallos: ", failures)
	quit(1 if failures else 0)


func check_anchor(audio: AudioController) -> void:
	var anchor: float = audio._rhythm_anchor
	check(anchor >= audio._audible_music_time and anchor - audio._audible_music_time <= Session.BEAT_SECONDS + 0.00001,
		"La jornada debe anclarse en el próximo pulso")
	check(is_equal_approx(anchor / Session.BEAT_SECONDS, roundf(anchor / Session.BEAT_SECONDS)),
		"El ancla debe caer sobre un pulso musical")


func check_advances(player: AudioStreamPlayer, phase: String) -> void:
	var position: float = player.get_playback_position()
	await create_timer(0.20).timeout
	check(player.playing and player.get_playback_position() > position, "La pista debe avanzar en " + phase)
