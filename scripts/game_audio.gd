extends Node
## Continuous kitchen soundtrack and synthesized action cues.
const RATE: int = 22050
const MUSIC_BPM: int = 100
const BEAT_SECONDS: float = 60.0 / MUSIC_BPM
const MUSIC_PATH: String = "res://assets/audio/la_cocina_despierta.ogg"

var sounds: Dictionary = {}
var voices: Array[AudioStreamPlayer] = []
var next_voice: int = 0
var _music: AudioStreamPlayer
var _loop_seconds: float = 0.0
var _last_position: float = 0.0
var _mixed_music_time: float = 0.0
var _audible_music_time: float = 0.0
var _resume_position: float = -1.0
var _rhythm_anchor: float = -1.0

func _ready() -> void:
	_music = AudioStreamPlayer.new()
	_music.name = "RhythmMusic"
	_music.bus = &"Music"
	_music.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	add_child(_music)
	_music.stream = load(MUSIC_PATH) as AudioStream
	for index: int in range(6):
		var voice := AudioStreamPlayer.new()
		voice.bus = &"SFX"
		add_child(voice)
		voices.append(voice)
	for event: String in ["chop", "cook", "turn", "serve", "buy", "accept", "error"]:
		sounds[event] = _make_sound(event)
	if _has_audio_output():
		_start_music()


func _start_music() -> void:
	if not _music.playing and _music.stream != null:
		_loop_seconds = _music.stream.get_length()
		_music.play()


func _process(_delta: float) -> void:
	_update_music_time()


func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED and is_instance_valid(_music):
		# The mix timestamp can still belong to a paused buffer.
		_resume_position = _music.get_playback_position()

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
	if is_instance_valid(_music):
		_music.stop()
		_music.stream = null
	for voice: AudioStreamPlayer in voices:
		voice.stop()
		voice.stream = null
	sounds.clear()
	voices.clear()


func start_rhythm(bpm: float = MUSIC_BPM) -> void:
	stop_rhythm()
	if not is_equal_approx(bpm, MUSIC_BPM):
		push_warning("La música de cocina está compuesta a %d BPM." % MUSIC_BPM)
		return
	if _music.playing:
		_update_music_time()
		_rhythm_anchor = next_beat_time(_audible_music_time)


func stop_rhythm() -> void:
	_rhythm_anchor = -1.0


func rhythm_time() -> float:
	# A negative clock tells the kitchen to use its simulated time.
	if _rhythm_anchor < 0.0 or not _has_audio_output() or not _music.playing:
		return -1.0
	_update_music_time()
	return maxf(0.0, _audible_music_time - _rhythm_anchor)


func _update_music_time() -> void:
	if not can_process() or not _music.playing or _music.stream_paused:
		return
	var position: float = _music.get_playback_position()
	if position == _resume_position:
		return
	_resume_position = -1.0
	_mixed_music_time += stream_progress(_last_position, position, _loop_seconds)
	_last_position = position
	var audible_time: float = _mixed_music_time + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
	_audible_music_time = maxf(_audible_music_time, audible_time)


static func stream_progress(previous: float, position: float, loop_seconds: float) -> float:
	var progress: float = position - previous
	if progress < -loop_seconds * 0.5:
		progress += loop_seconds
	return progress


static func next_beat_time(audible_time: float) -> float:
	var next_beat: float = (floorf(audible_time / BEAT_SECONDS) + 1.0) * BEAT_SECONDS
	return next_beat if next_beat > audible_time else next_beat + BEAT_SECONDS


func _has_audio_output() -> bool:
	return DisplayServer.get_name() != "headless" and AudioServer.get_driver_name() != "Dummy"
