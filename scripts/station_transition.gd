extends ColorRect
## A warm dip over the backdrop while the tools and timing marks stay readable.

const DURATION: float = 0.27
const PEAK_ALPHA: float = 0.32
const REDUCED_ALPHA: float = 0.16

var _fade: Tween


func play(ambient_motion: bool) -> void:
	reset()
	color.a = PEAK_ALPHA if ambient_motion else REDUCED_ALPHA
	show()
	_fade = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_BOUND)
	_fade.tween_property(self, "color:a", 0.0, DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_fade.tween_callback(hide)


func reset() -> void:
	if _fade and _fade.is_valid():
		_fade.kill()
	_fade = null
	color.a = 0.0
	hide()
