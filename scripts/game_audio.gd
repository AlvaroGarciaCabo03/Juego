extends Node
## Original short synthesized cues; no downloaded audio or extra dependencies.
const RATE: int = 22050
var sounds: Dictionary = {}
var voices: Array[AudioStreamPlayer] = []
var next_voice: int = 0
var _music: AudioStreamPlayer
var _rhythm_stream: AudioStream
var _rhythm_active: bool = false

func _ready() -> void:
	_music = AudioStreamPlayer.new()
	_music.name = "RhythmMusic"
	_music.bus = &"Music"
	add_child(_music)
	_rhythm_stream = load("res://assets/audio/rhythm_100.wav") as AudioStream
	for index: int in range(6):
		var voice := AudioStreamPlayer.new()
		voice.bus = &"SFX"
		add_child(voice)
		voices.append(voice)
	for event: String in ["chop", "cook", "turn", "serve", "buy", "accept", "error"]:
		sounds[event] = _make_sound(event)

func play(event: String) -> void:
	# Headless test runs have no audible output and need no active playback.
	if DisplayServer.get_name() == "headless" or AudioServer.get_driver_name() == "Dummy":
		return
	if not sounds.has(event) or voices.is_empty():
		return
	var voice: AudioStreamPlayer = voices[next_voice]
	next_voice = (next_voice + 1) % voices.size()
	voice.stream = sounds[event]
	voice.play()

func _make_sound(event: String) -> AudioStreamWAV:
	var duration: float = 0.12
	if event in ["serve", "buy"]:
		duration = 0.32
	var sample_count: int = int(RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(sample_count * 2)
	for index: int in range(sample_count):
		var t: float = float(index) / RATE
		var frequency: float = 440.0
		var envelope: float = minf(t * 400.0, 1.0) * pow(1.0 - t / duration, 2.0)
		var sample: float = 0.0
		match event:
			"chop":
				sample = (sin(t * TAU * (190.0 - t * 850.0)) * 0.7 + sin(t * TAU * 1923.0) * 0.18) * exp(-t * 35.0)
			"cook", "turn":
				frequency = 240.0 + t * 1100.0
				sample = sin(t * TAU * frequency) * 0.35 + sin(t * TAU * 2301.0) * exp(-t * 25.0) * 0.15
			"serve", "buy":
				var notes: Array[float] = [523.25, 659.25, 783.99]
				frequency = notes[mini(int(t / 0.10), 2)]
				sample = sin(t * TAU * frequency) * 0.6 + sin(t * TAU * frequency * 2.0) * 0.10
			"accept":
				sample = sin(t * TAU * 523.25) * 0.5
			"error":
				sample = sin(t * TAU * 174.61) * 0.3
		bytes.encode_s16(index * 2, int(clampf(sample * envelope * 0.24, -1.0, 1.0) * 32767.0))
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = RATE
	sound.data = bytes
	return sound

func _exit_tree() -> void:
	stop_rhythm()
	_music.stream = null
	_rhythm_stream = null
	for voice: AudioStreamPlayer in voices:
		voice.stop()
		voice.stream = null
	sounds.clear()
	voices.clear()


func start_rhythm(bpm: float = 100.0) -> void:
	stop_rhythm()
	if not is_equal_approx(bpm, 100.0):
		push_warning("Esta pista de prueba está compuesta a 100 BPM.")
		return
	_rhythm_active = true
	if _has_audio_output() and _rhythm_stream != null:
		_music.stream = _rhythm_stream
		_music.play()


func stop_rhythm() -> void:
	_rhythm_active = false
	if is_instance_valid(_music):
		_music.stop()


func rhythm_time() -> float:
	# Negative means no physical output: the gameplay controller uses its delta clock.
	# Muting Music is not absence of hardware and must never alter timing.
	if not _rhythm_active or not _has_audio_output() or not _music.playing:
		return -1.0
	return maxf(0.0, _music.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency())


func _has_audio_output() -> bool:
	return DisplayServer.get_name() != "headless" and AudioServer.get_driver_name() != "Dummy"
