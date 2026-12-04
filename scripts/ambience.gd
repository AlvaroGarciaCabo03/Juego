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
		var x: float = 116.0 + i * 230.0 + floor(sin(phase * TAU) * 4.0) * 2.0
		var y: float = 182.0 - floor(phase * 26.0) * 2.0
		var opacity: float = sin(phase * PI) * 0.22
		draw_rect(Rect2(x, y, 2, 2), Color(0.98, 0.84, 0.58, opacity))
	if station == 1:
		_draw_steam(t)

func _draw_steam(t: float) -> void:
	# Connected two-pixel clusters, not a string of translucent squares.
	# Four hand-authored curl silhouettes; animation shifts by whole art pixels.
	var curls: Array[PackedInt32Array] = [
		PackedInt32Array([0, 0, 0, 1, 2, 2, 2, 1, 0, -1, -1, 0]),
		PackedInt32Array([0, 0, 1, 2, 2, 2, 1, 0, -1, -1, 0, 1]),
		PackedInt32Array([0, 1, 2, 2, 2, 1, 0, -1, -1, 0, 1, 1]),
		PackedInt32Array([0, 0, 1, 1, 0, -1, -1, 0, 1, 2, 2, 1])
	]
	for wisp: int in range(3):
		var progress: float = fposmod(t / 4.0 + wisp / 3.0, 1.0)
		var shape: PackedInt32Array = curls[(int(t * 4.0) + wisp) % 4]
		var origin := Vector2(464 + wisp * 40, 312 - floor(progress * 30.0) * 2)
		var alpha: float = 0.38 if progress < 0.65 else 0.22
		if progress < 0.08 or progress > 0.92:
			alpha = 0.10
		for row: int in range(shape.size()):
			var at: Vector2 = origin + Vector2(shape[row] * 2, -row * 4)
			draw_rect(Rect2(at, Vector2(4, 4)), Color(0.92, 0.86, 0.72, alpha))
