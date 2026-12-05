extends SceneTree
## Rebuild the original 100 BPM chiptune bed: 48 beats, no external samples.
const RATE: int = 22050
const BPM: float = 100.0

func _initialize() -> void:
	var length: float = 48.0 * 60.0 / BPM
	var count: int = int(length * RATE)
	var pcm := PackedByteArray()
	pcm.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261204
	var bass_notes: Array[float] = [130.81, 98.0, 110.0, 87.31]
	var melody: Array[float] = [523.25, 659.25, 783.99, 659.25, 880.0, 783.99, 659.25, 587.33]
	for index: int in range(count):
		var t: float = float(index) / RATE
		var beats: float = t * BPM / 60.0
		var beat_index: int = int(beats)
		var within: float = fposmod(beats, 1.0) * 60.0 / BPM
		var eighth: float = fposmod(beats * 2.0, 1.0) * 30.0 / BPM
		var noise: float = rng.randf_range(-1.0, 1.0)
		var sample: float = 0.0
		# Every quarter note has a short wooden tick: the readable gameplay pulse.
		sample += sin(within * TAU * 1150.0) * exp(-within * 115.0) * 0.065
		if beat_index % 2 == 0:
			var kick_phase: float = 60.0 * within + 0.9 * (1.0 - exp(-within * 40.0))
			sample += sin(TAU * kick_phase) * exp(-within * 18.0) * 0.17
		else:
			sample += noise * exp(-within * 32.0) * 0.10
			sample += sin(within * TAU * 190.0) * exp(-within * 24.0) * 0.04
		sample += noise * exp(-eighth * 85.0) * 0.022
		# Musical parts enter after the four-beat count-in, retaining the same grid.
		if beat_index >= 4:
			var bass: float = bass_notes[((beat_index - 4) / 4) % 4]
			sample += (sin(TAU * bass * t) + 0.18 * sin(TAU * bass * t * 2.0)) * exp(-within * 6.0) * 0.072
			var note_index: int = int((beats - 4.0) * 2.0)
			var pitch: float = melody[(note_index / 2 + (beat_index / 8)) % melody.size()]
			if note_index % 4 != 3:
				sample += (sin(TAU * pitch * t) + 0.1 * sin(TAU * pitch * t * 3.0)) * minf(eighth * 250.0, 1.0) * exp(-eighth * 9.0) * 0.053
		var fade: float = minf((length - t) * 10.0, 1.0)
		pcm.encode_s16(index * 2, int(clampf(sample * fade, -0.8, 0.8) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = pcm
	var result: Error = stream.save_to_wav("res://assets/audio/rhythm_100.wav")
	print("Original rhythm track: 100 BPM, 48 beats, ", length, " seconds; save status=", result)
	quit(0 if result == OK else 1)
