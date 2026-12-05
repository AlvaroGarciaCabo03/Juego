extends Control
## Native, self-contained cooking illustration. Presentation never spends resources.
const INK := Color("39291f")
const CREAM := Color("f6dfb1")
var _kind: String = "ingredients"
var _appearance: float = 1.0
var _clock: float = 0.0
var _celebrating: bool = false
var _last_frame: int = -1
var _last_motion: bool = true

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	queue_redraw()

func show_dish(kind: String, discovered: bool = false) -> void:
	_kind = kind if kind in ["ingredients", "salad", "sofrito"] else "ingredients"
	_appearance = 0.0 if _kind != "ingredients" else 1.0
	_clock = 0.0
	_celebrating = discovered
	_last_frame = -1
	queue_redraw()

func reset_plate() -> void:
	show_dish("ingredients")

func get_kind() -> String:
	return _kind

func _process(delta: float) -> void:
	var motion: bool = true
	if has_node("/root/AppSettings"):
		motion = bool(get_node("/root/AppSettings").values.get("ambient_motion", true))
	var was_appearing: bool = _appearance < 1.0
	_clock += delta
	_appearance = minf(1.0, _appearance + delta / (0.85 if _celebrating else 0.5)) if motion else 1.0
	var frame: int = int(_clock * 8.0)
	if was_appearing or (_kind == "sofrito" and motion and frame != _last_frame) or motion != _last_motion or (_celebrating and _clock < 1.2):
		queue_redraw()
	_last_frame = frame
	_last_motion = motion

func _poly(points: Array, color: Color) -> void:
	var packed := PackedVector2Array()
	for point: Vector2 in points:
		packed.append(point)
	draw_colored_polygon(packed, color)

func _ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i: int in range(48):
		var angle: float = TAU * i / 48.0
		points.append((center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y)).snapped(Vector2(2, 2)))
	draw_colored_polygon(points, color)

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, size / Vector2(600, 300))
	draw_rect(Rect2(0, 0, 600, 300), Color("3b5848"))
	for y: int in [0, 60, 120, 180, 240]:
		draw_rect(Rect2(0, y + 56, 600, 4), Color("2c4537"))
		for x: int in range(6):
			var start: float = float((x * 109 + y * 3) % 600)
			draw_rect(Rect2(start, y + 18, 30, 2), Color("45604d"))
	if _kind == "ingredients":
		_draw_board()
	else:
		var rise: float = floorf((1.0 - _appearance) * 12.0) * 2.0
		draw_set_transform(Vector2(0, rise), 0.0, size / Vector2(600, 300))
		_draw_plate()
		if _kind == "salad":
			_draw_salad()
		else:
			_draw_sofrito()
		if _celebrating and _clock < 1.2:
			_draw_sparkles()

func _draw_board() -> void:
	draw_rect(Rect2(96, 46, 408, 222), INK)
	draw_rect(Rect2(92, 40, 408, 218), Color("bc8b52"))
	draw_rect(Rect2(100, 48, 392, 202), Color("d0a56d"))
	for x: int in [116, 154, 204, 258, 326, 390, 448]:
		draw_rect(Rect2(x, 58, 2, 180), Color("bc925e"))
	_ellipse(Vector2(114, 62), Vector2(6, 6), INK)
	_draw_tomato(Vector2(220, 150))
	_draw_onion(Vector2(390, 152))
	# A knife beside the ingredients, its handle and blade on the same pixel grid.
	_poly([Vector2(128, 196), Vector2(192, 106), Vector2(208, 112), Vector2(202, 138), Vector2(146, 208)], Color("d8ddd1"))
	_poly([Vector2(128, 196), Vector2(146, 208), Vector2(114, 244), Vector2(100, 232)], Color("63402b"))
	draw_rect(Rect2(116, 222, 4, 4), Color("d8b27b"))

func _draw_tomato(at: Vector2) -> void:
	_ellipse(at + Vector2(4, 8), Vector2(58, 46), INK)
	_ellipse(at, Vector2(56, 46), Color("a6422e"))
	_ellipse(at + Vector2(-4, -6), Vector2(50, 38), Color("d6633d"))
	_ellipse(at + Vector2(-16, -18), Vector2(16, 8), Color("ed9870"))
	_poly([at + Vector2(-20, -42), at + Vector2(-4, -38), at + Vector2(4, -54), at + Vector2(8, -38), at + Vector2(26, -40), at + Vector2(12, -30), at + Vector2(18, -22), at + Vector2(2, -28), at + Vector2(-12, -22), at + Vector2(-10, -34)], Color("466442"))

func _draw_onion(at: Vector2) -> void:
	_ellipse(at + Vector2(4, 8), Vector2(50, 46), INK)
	_ellipse(at, Vector2(48, 44), Color("a77e9c"))
	_ellipse(at + Vector2(-6, -4), Vector2(38, 38), Color("c4a0b2"))
	for offset: int in [-22, -6, 10, 26]:
		var line := PackedVector2Array([at + Vector2(0, -38), at + Vector2(offset, -18), at + Vector2(offset + 4, 10), at + Vector2(offset / 2, 36)])
		draw_polyline(line, Color("e4c4ca"), 2.0, false)
	_poly([at + Vector2(-8, -36), at + Vector2(4, -66), at + Vector2(14, -66), at + Vector2(8, -40)], Color("b28c87"))

func _draw_plate() -> void:
	_ellipse(Vector2(304, 178), Vector2(216, 104), Color("293e31"))
	_ellipse(Vector2(300, 158), Vector2(216, 104), Color("b89760"))
	_ellipse(Vector2(300, 152), Vector2(216, 100), CREAM)
	_ellipse(Vector2(300, 152), Vector2(198, 84), Color("c8aa73"))
	_ellipse(Vector2(300, 148), Vector2(194, 80), Color("eed59e"))
	_ellipse(Vector2(300, 152), Vector2(162, 62), Color("dec18a"))

func _draw_salad() -> void:
	# Large fresh wedges and pale onion arcs, not extra ingredients.
	var pieces: Array[Vector2] = [Vector2(224, 120), Vector2(286, 128), Vector2(350, 118), Vector2(392, 148), Vector2(332, 174), Vector2(264, 182), Vector2(202, 158)]
	for i: int in range(pieces.size()):
		var at: Vector2 = pieces[i]
		_poly([at + Vector2(-26, -10), at + Vector2(18, -20), at + Vector2(30, 14), at + Vector2(-8, 24), at + Vector2(-30, 10)], Color("a6422e"))
		_poly([at + Vector2(-22, -10), at + Vector2(16, -16), at + Vector2(24, 10), at + Vector2(-8, 18)], Color("d96542"))
		draw_rect(Rect2(at + Vector2(-8, -8), Vector2(6, 4)), Color("f4b77a"))
		draw_rect(Rect2(at + Vector2(8, 6), Vector2(4, 6)), Color("f4b77a"))
	for at: Vector2 in [Vector2(240, 156), Vector2(310, 106), Vector2(360, 170)]:
		_ellipse(at, Vector2(30, 14), Color("d8b1c2"))
		_ellipse(at + Vector2(0, -4), Vector2(26, 10), Color("f4dddf"))
		_ellipse(at + Vector2(0, -4), Vector2(20, 6), Color("d96542"))

func _draw_sofrito() -> void:
	_ellipse(Vector2(300, 154), Vector2(158, 60), Color("8e432c"))
	_ellipse(Vector2(298, 148), Vector2(150, 54), Color("af5731"))
	for index: int in range(44):
		var angle: float = index * 2.399963
		var radius: float = sqrt(float(index) / 44.0)
		var at := (Vector2(300, 148) + Vector2(cos(angle) * 136, sin(angle) * 46) * radius).snapped(Vector2(2, 2))
		var color := Color("cf7040") if index % 3 != 0 else Color("ddae6b")
		draw_rect(Rect2(at, Vector2(10 if index % 2 else 14, 6)), color)
	if _last_motion:
		for wisp: int in range(3):
			var phase: float = fposmod(_clock / 2.0 + wisp / 3.0, 1.0)
			for row: int in range(8):
				var bend: float = roundf(sin(row * 0.7 + phase * TAU) * 3.0) * 2
				draw_rect(Rect2(242 + wisp * 52 + bend, 110 - phase * 38 - row * 4, 4, 4), Color(0.96, 0.88, 0.72, sin(phase * PI) * 0.25))

func _draw_sparkles() -> void:
	for i: int in range(8):
		var angle: float = TAU * i / 8.0
		var radius: float = 132 + _clock * 20
		var at := (Vector2(300, 144) + Vector2(cos(angle) * radius, sin(angle) * radius * 0.55)).snapped(Vector2(2, 2))
		var alpha: float = maxf(0.0, 1.0 - _clock / 1.2)
		draw_rect(Rect2(at - Vector2(2, 6), Vector2(4, 12)), Color(1.0, 0.82, 0.40, alpha))
		draw_rect(Rect2(at - Vector2(6, 2), Vector2(12, 4)), Color(1.0, 0.82, 0.40, alpha))
