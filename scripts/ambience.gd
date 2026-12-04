extends Control
## Subtle pixel clusters over the approved illustration. No bitmap edits.
## Eight held poses per second, integer coordinates, fixed seedless loops.

@export var motion_enabled: bool = true
var station: int = 0
var elapsed: float = 0.0
var pose: int = -1
var artwork_material: ShaderMaterial
const LOOP_SECONDS: float = 24.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	artwork_material = (get_parent().get_node("Artwork") as TextureRect).material as ShaderMaterial

func _process(delta: float) -> void:
	if not motion_enabled:
		artwork_material.set_shader_parameter("motion_enabled", false)
		return
	elapsed = fposmod(elapsed + delta, LOOP_SECONDS)
	var next_pose: int = int(elapsed * 8.0)
	if next_pose == pose:
		return
	pose = next_pose
	artwork_material.set_shader_parameter("motion_enabled", true)
	artwork_material.set_shader_parameter("clock", pose / 8.0)
	queue_redraw()

func select_station(index: int) -> void:
	station = index
	artwork_material.set_shader_parameter("station", index)
	queue_redraw()

func _draw() -> void:
	var t: float = pose / 8.0
	# Four barely visible dust clusters, confined to background light, never the UI.
	for i: int in range(4):
		var phase: float = fposmod(t / 12.0 + i * 0.25, 1.0)
		var x: float = 116.0 + i * 230.0 + round(sin(phase * TAU) * 9.0)
		var y: float = 182.0 - round(phase * 52.0)
		var opacity: float = sin(phase * PI) * 0.22
		draw_rect(Rect2(x, y, 2, 2), Color(0.98, 0.84, 0.58, opacity))
	if station == 1:
		_draw_steam(t)

func _draw_steam(t: float) -> void:
	# Three translucent curls rise from the pan in staggered four-second cycles.
	# The original pale steam remains, with a gentle local shader displacement.
	for wisp: int in range(3):
		var progress: float = fposmod(t / 4.0 + wisp / 3.0, 1.0)
		var base := Vector2(464 + wisp * 40, 305 - round(progress * 91.0))
		var fade: float = sin(progress * PI) * 0.20
		for segment: int in range(10):
			var bend: float = round(sin(segment * 0.48 + progress * TAU) * 6.0)
			var at: Vector2 = base + Vector2(bend, -segment * 3)
			var alpha: float = fade * sin((segment + 1) / 11.0 * PI)
			draw_rect(Rect2(at, Vector2(4, 4)), Color(0.92, 0.86, 0.72, alpha))
