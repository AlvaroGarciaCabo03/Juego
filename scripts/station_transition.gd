extends ColorRect
## A warm veil that lifts as the next station appears.

const DURATION: float = 0.40
const HOLD_SECONDS: float = 0.06
const PEAK_ALPHA: float = 0.94
const REDUCED_ALPHA: float = 0.77

var _fade: Tween
var _clock_start: float = -1.0
var _peak: float = 0.0


func play(ambient_motion: bool, clock_start: float = -1.0) -> void:
	reset()
	_clock_start = clock_start
	_peak = PEAK_ALPHA if ambient_motion else REDUCED_ALPHA
	color.a = _peak
	show()
	if _clock_start >= 0.0:
		return

	# The music has stopped by the time service appears.
	_fade = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_BOUND)
	_fade.tween_interval(HOLD_SECONDS)
	_fade.tween_method(_apply_age, HOLD_SECONDS, DURATION, DURATION - HOLD_SECONDS)
	_fade.tween_callback(hide)


func update_clock(elapsed: float) -> void:
	if _clock_start >= 0.0:
		_apply_age(maxf(elapsed - _clock_start, 0.0))


func _apply_age(age: float) -> void:
	if age >= DURATION - 0.000001:
		color.a = 0.0
		hide()
		return
	color.a = Tween.interpolate_value(_peak, -_peak, maxf(age - HOLD_SECONDS, 0.0),
		DURATION - HOLD_SECONDS, Tween.TRANS_SINE, Tween.EASE_IN_OUT)


func reset() -> void:
	if _fade and _fade.is_valid():
		_fade.kill()
	_fade = null
	_clock_start = -1.0
	color.a = 0.0
	hide()
