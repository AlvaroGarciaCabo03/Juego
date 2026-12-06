extends Control
## The interactive tools and timing marks are composited onto the station artwork.

signal cut_requested
signal stir_requested(point: Vector2)

const Session := preload("res://scripts/game_session.gd")
const NUMBER_FONT: Font = preload("res://assets/fonts/PixelifySans.ttf")
const PIXEL_SIZE: float = 2.0
const GOLD := Color("ffc569")
const CREAM := Color("fff1c8")
const DARK := Color("301e17")
const RED := Color("ff9c88")
const APPROACH_SECONDS: float = 1.0
const APPROACH_PADDING: float = 35.0
const KNIFE_APPROACH_SECONDS: float = 0.90
const KNIFE_GUIDE_SPREAD: float = 68.0
const CARROT_HIT_MARGIN: float = 12.0
const BOARD_LABEL_OFFSET := Vector2(-72, -79)
const KNIFE_LIFT := Vector2(8, -49)
const KNIFE_CONTACT_SECONDS: float = 0.045
const SLICE_SETTLE_SECONDS: float = 0.25
const CARROT_ADVANCE_PER_CUT: float = 9.0
const SLICE_SHADOW := Color(0.21, 0.09, 0.04, 0.29)
const STIR_REACH_SECONDS: float = 0.075
const STIR_SWEEP_SECONDS: float = 0.23
const STIR_SETTLE_SECONDS: float = 0.49
const STIR_ORBIT := Vector2(88, 38)
const FEEDBACK_SECONDS: float = 0.30
const TARGET_FILL := Color("3c2824")
const INGREDIENT_OFFSETS: Array[Vector2] = [Vector2(-14, 6), Vector2(-4, 13), Vector2(9, 8)]
const INGREDIENT_COLORS: Array[Color] = [Color("e38e3d"), Color("efbd52"), Color("8ba147")]
const SLICE_OFFSETS: Array[Vector2] = [
	Vector2(-24, 31), Vector2(-45, 37), Vector2(-68, 28), Vector2(-90, 43),
	Vector2(-110, 31), Vector2(-56, 56), Vector2(-82, 61), Vector2(-113, 55),
]

@export var knife_texture: Texture2D
@export var knife_texture_contact := Vector2.ZERO
@export var knife_scale: float = 1.0
@export var cut_contact := Vector2(531, 347)
@export var spoon_texture: Texture2D
@export var spoon_texture_bowl := Vector2.ZERO
@export var spoon_scale: float = 1.0
@export var spoon_rest := Vector2(400, 350)

@export_group("Carrot")
@export var carrot_texture: Texture2D
@export var carrot_region := Rect2()
@export var carrot_size := Vector2(150, 55)
@export var carrot_slice_texture: Texture2D
@export var carrot_slice_region := Rect2()
@export var carrot_slice_size := Vector2(22, 16)

var _session: Session
var _station: int = Session.Station.BOARD
var _cut_started: float = -1.0
var _last_slice: float = -1.0
var _slices: int = 0
var _stir_started: float = -1.0
var _stir_from := Vector2.ZERO
var _stir_target := Vector2.ZERO
var _stir_final: bool = false
var _pointer_position := Vector2.INF


func _ready() -> void:
	mouse_exited.connect(_clear_pointer)


func bind_session(session: Session) -> void:
	_session = session
	_session.changed.connect(_on_session_changed)
	_session.clock_changed.connect(queue_redraw)


func show_station(station: int) -> void:
	_station = station
	queue_redraw()


func play_cut(judgement: Session.Judgement) -> void:
	_cut_started = _session.elapsed
	if judgement in [Session.Judgement.PERFECT, Session.Judgement.GOOD]:
		_slices += 1
		_last_slice = _cut_started
	queue_redraw()


func play_stir(index: int) -> void:
	_stir_from = spoon_bowl_position()
	_stir_started = _session.elapsed
	_stir_target = Session.pan_target(index)
	_stir_final = index == Session.TOTAL_NOTES - 1
	queue_redraw()


func knife_blade_position() -> Vector2:
	if _cut_started < 0.0:
		return cut_contact + KNIFE_LIFT
	var age: float = _session.elapsed - _cut_started
	if age < KNIFE_CONTACT_SECONDS:
		return cut_contact + KNIFE_LIFT * pow(1.0 - age / KNIFE_CONTACT_SECONDS, 2.0)
	return cut_contact + KNIFE_LIFT * smoothstep(0.09, 0.26, age)


func spoon_bowl_position() -> Vector2:
	if _stir_started < 0.0:
		return spoon_rest
	var age: float = _session.elapsed - _stir_started
	if age < STIR_REACH_SECONDS:
		var reach: float = smoothstep(0.0, STIR_REACH_SECONDS, age)
		var bend: Vector2 = _stir_from.lerp(_stir_target, 0.5).lerp(Session.PAN_CENTER, 0.24)
		return _stir_from.bezier_interpolate(bend, bend, _stir_target, reach)
	var sweep: float = smoothstep(STIR_REACH_SECONDS, STIR_SETTLE_SECONDS, age)
	var orbit: Vector2 = (_stir_target - Session.PAN_CENTER) / STIR_ORBIT
	var point: Vector2 = Session.PAN_CENTER + orbit.rotated(0.63 * sweep) * STIR_ORBIT * (1.0 - 0.25 * sweep)
	if _stir_final:
		return point.lerp(spoon_rest, smoothstep(STIR_SETTLE_SECONDS, 0.58, age))
	return point


func approach_radius(index: int) -> float:
	var seconds_left: float = _session.note_time(index) - _session.elapsed
	return Session.PAN_TARGET_RADIUS + APPROACH_PADDING * clampf(seconds_left / APPROACH_SECONDS, 0.0, 1.0)


func knife_guide_offset(index: int) -> float:
	var seconds_left: float = _session.note_time(index) - _session.elapsed
	return KNIFE_GUIDE_SPREAD * clampf(seconds_left / KNIFE_APPROACH_SECONDS, 0.0, 1.0)


func count_in_number() -> int:
	if _session.phase != Session.Phase.COUNT_IN:
		return 0
	return Session.COUNT_BEATS - floori(_session.elapsed / Session.BEAT_SECONDS)


func knife_feedback_progress() -> float:
	if _session.phase != Session.Phase.KNIFE or _session.next_note == 0:
		return 1.0
	return _feedback_progress()


func pan_feedback_progress() -> float:
	if _session.phase != Session.Phase.PAN or _session.next_note <= Session.NOTES_PER_HALF:
		return 1.0
	return _feedback_progress()


func _feedback_progress() -> float:
	var age: float = _session.elapsed - _session.judgement_time
	return clampf(age / FEEDBACK_SECONDS, 0.0, 1.0)


func _on_session_changed() -> void:
	if _session.phase == Session.Phase.COUNT_IN:
		_cut_started = -1.0
		_last_slice = -1.0
		_slices = 0
		_stir_started = -1.0
	queue_redraw()


func _has_point(point: Vector2) -> bool:
	if not is_instance_valid(_session):
		return false
	if _session.phase == Session.Phase.KNIFE:
		return carrot_rect(_slices).grow(CARROT_HIT_MARGIN).has_point(point)
	if _session.phase == Session.Phase.PAN and _session.next_note < Session.TOTAL_NOTES:
		return Session.is_over_pan(point) or Session.is_pan_target_hit(_session.next_note, point)
	return false


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_pointer_position = event.position
		queue_redraw()
	if event is not InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if not event.pressed or not _has_point(event.position):
		return
	if _session.phase == Session.Phase.KNIFE:
		cut_requested.emit()
	elif _session.phase == Session.Phase.PAN:
		stir_requested.emit(event.position)


func _clear_pointer() -> void:
	_pointer_position = Vector2.INF
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(_session):
		return
	match _station:
		Session.Station.BOARD:
			_draw_board()
		Session.Station.PAN:
			_draw_pan()


func _draw_board() -> void:
	var slice_age: float = _session.elapsed - _last_slice
	var has_fresh_slice: bool = _last_slice >= 0.0 and slice_age < SLICE_SETTLE_SECONDS
	var shown_slices: int = _slices
	if has_fresh_slice and slice_age < KNIFE_CONTACT_SECONDS:
		shown_slices -= 1
	_draw_carrot(shown_slices)
	for index: int in range(shown_slices):
		var progress: float = 1.0
		if index == shown_slices - 1 and has_fresh_slice:
			progress = smoothstep(KNIFE_CONTACT_SECONDS, SLICE_SETTLE_SECONDS, slice_age)
		_draw_carrot_slice(index, progress)

	if knife_texture:
		_draw_tool(knife_texture, knife_texture_contact, knife_scale, knife_blade_position())
	if _cut_started >= 0.0:
		var impact_age: float = _session.elapsed - _cut_started - KNIFE_CONTACT_SECONDS
		if impact_age >= 0.0 and impact_age < 0.14:
			var sliced: bool = _cut_started == _last_slice
			_draw_impact(cut_contact, impact_age / 0.14, GOLD if sliced else CREAM, sliced)

	_draw_board_rhythm()


func _draw_board_rhythm() -> void:
	var position_on_board: Vector2 = cut_contact + BOARD_LABEL_OFFSET
	var count: int = count_in_number()
	if count > 0:
		var beat_age: float = fposmod(_session.elapsed, Session.BEAT_SECONDS)
		var opacity: float = 1.0 - 0.65 * smoothstep(0.13, Session.BEAT_SECONDS, beat_age)
		_draw_centered_text(position_on_board, str(count), 38, Color(GOLD, opacity), 7)
	elif _session.phase == Session.Phase.KNIFE:
		_draw_knife_guide()
		var progress: float = knife_feedback_progress()
		if progress < 1.0:
			_draw_judgement(position_on_board - Vector2(0, 8.0 * progress), progress)


func _draw_knife_guide() -> void:
	var index: int = _session.next_note
	if index >= Session.NOTES_PER_HALF:
		return

	var guide_distance: float = knife_guide_offset(index)
	var seconds_left: float = _session.note_time(index) - _session.elapsed
	var at_pulse: bool = absf(seconds_left) <= Session.PERFECT_WINDOW + Session.TIMING_EPSILON
	var top: Vector2 = cut_contact + Vector2(0, -32)
	var bottom: Vector2 = cut_contact + Vector2(0, 3)
	draw_line(top, bottom, Color(DARK, 0.92), 2.0 * PIXEL_SIZE)
	draw_line(top, bottom, GOLD if at_pulse else Color(CREAM, 0.62), PIXEL_SIZE)

	if seconds_left > KNIFE_APPROACH_SECONDS:
		return
	var alpha: float = 1.0 - 0.5 * smoothstep(0.70, KNIFE_APPROACH_SECONDS, seconds_left)
	var tint := Color(GOLD if at_pulse else CREAM, alpha)
	for side: float in [-1.0, 1.0]:
		var upper: Vector2 = (top + Vector2(side * guide_distance, 0)).round()
		var lower: Vector2 = (bottom + Vector2(side * guide_distance, 0)).round()
		var end_cap := Vector2(-side * minf(8.0, guide_distance), 0)
		var bracket := PackedVector2Array([upper + end_cap, upper, lower, lower + end_cap])
		draw_polyline(bracket, Color(DARK, alpha), 2.0 * PIXEL_SIZE)
		draw_polyline(bracket, tint, PIXEL_SIZE)


func carrot_rect(slices: int) -> Rect2:
	# Leave the cut end under the blade as the carrot gets shorter.
	var width: float = carrot_size.x - slices * CARROT_ADVANCE_PER_CUT
	var origin: Vector2 = (cut_contact + Vector2(-width, 5.0 - carrot_size.y)).round()
	return Rect2(origin, Vector2(width, carrot_size.y))


func _draw_carrot(slices: int) -> void:
	if not carrot_texture or not carrot_region.has_area():
		return

	var visible_carrot: Rect2 = carrot_rect(slices)
	var source: Rect2 = carrot_region
	source.size.x *= visible_carrot.size.x / carrot_size.x
	draw_texture_rect_region(carrot_texture, visible_carrot, source)


func _draw_carrot_slice(index: int, progress: float) -> void:
	if not carrot_slice_texture or not carrot_slice_region.has_area():
		return

	var ground: Vector2 = (cut_contact + SLICE_OFFSETS[index] * progress).round()
	var hop: float = sin(progress * PI)
	var size_factor: float = 0.85 + (index % 3) * 0.075
	var slice_size: Vector2 = carrot_slice_size * size_factor
	draw_set_transform(ground + Vector2(0, slice_size.y * 0.35), 0.0, Vector2(1.0, 0.32))
	draw_circle(Vector2.ZERO, slice_size.x * (0.46 - 0.12 * hop), SLICE_SHADOW)

	var center: Vector2 = (ground - Vector2(0, 13.0 * hop)).round()
	draw_set_transform(center, hop * -0.5)
	draw_texture_rect_region(carrot_slice_texture, Rect2(-slice_size / 2.0, slice_size), carrot_slice_region)
	draw_set_transform(Vector2.ZERO)


func _draw_pan() -> void:
	if spoon_texture:
		_draw_tool(spoon_texture, spoon_texture_bowl, spoon_scale, spoon_bowl_position())
	if _session.phase != Session.Phase.PAN:
		return

	_draw_stirred_ingredients()
	_draw_pan_feedback()
	var next: int = _session.next_note
	if next < Session.TOTAL_NOTES:
		if next + 1 < Session.TOTAL_NOTES:
			_draw_pan_preview(next)
		_draw_target(next)


func _draw_stirred_ingredients() -> void:
	var stir_age: float = _session.elapsed - _stir_started
	if _stir_started < 0.0 or stir_age < STIR_REACH_SECONDS or stir_age >= STIR_SWEEP_SECONDS:
		return
	var progress: float = inverse_lerp(STIR_REACH_SECONDS, STIR_SWEEP_SECONDS, stir_age)
	var opacity: float = 1.0 - smoothstep(0.65, 1.0, progress)
	var bowl: Vector2 = spoon_bowl_position()
	for index: int in INGREDIENT_OFFSETS.size():
		var offset: Vector2 = INGREDIENT_OFFSETS[index].rotated(progress * 0.8)
		var center: Vector2 = (bowl + offset * (1.0 + progress * 0.45)).round()
		draw_rect(Rect2(center + Vector2(-3, -1), Vector2(7, 5)), Color(DARK, opacity))
		draw_rect(Rect2(center + Vector2(-3, -3), Vector2(6, 5)), Color(INGREDIENT_COLORS[index], opacity))
		draw_rect(Rect2(center + Vector2(-2, -3), Vector2(3, 1)), Color(CREAM, opacity * 0.70))


func _draw_pan_preview(index: int) -> void:
	var center: Vector2 = Session.pan_target(index)
	var preview: Vector2 = Session.pan_target(index + 1)
	var start: Vector2 = (center - Session.PAN_CENTER) / STIR_ORBIT
	var finish: Vector2 = (preview - Session.PAN_CENTER) / STIR_ORBIT
	var arc: float = start.angle_to(finish)
	for step: int in range(1, 10):
		var progress: float = step / 10.0
		var radial: Vector2 = start.normalized().rotated(arc * progress)
		var point: Vector2 = Session.PAN_CENTER + radial * lerpf(start.length(), finish.length(), progress) * STIR_ORBIT
		if point.distance_to(center) <= Session.PAN_TARGET_RADIUS + 5.0 or point.distance_to(preview) <= Session.PAN_PREVIEW_RADIUS + 3.0:
			continue
		draw_circle(point.round(), 2.5, Color(DARK, 0.75))
		draw_circle(point.round(), 1.5, Color(CREAM, 0.60))
	draw_circle(preview, Session.PAN_PREVIEW_RADIUS, Color(DARK, 0.75))
	draw_circle(preview, Session.PAN_PREVIEW_RADIUS - 2.0, Color(CREAM, 0.55), false, 2.0)
	draw_circle(preview, 2.0, Color(CREAM, 0.60))


func _draw_pan_feedback() -> void:
	var progress: float = pan_feedback_progress()
	if progress >= 1.0:
		return
	var center: Vector2 = Session.pan_target(_session.next_note - 1)
	var opacity: float = 1.0 - smoothstep(0.53, 1.0, progress)
	var tint: Color = _judgement_color(progress)
	var ripple_radius: float = Session.PAN_TARGET_RADIUS + 17.0 * progress
	if _session.last_judgement == Session.Judgement.MISS:
		ripple_radius = Session.PAN_TARGET_RADIUS - 4.0 * progress
	elif progress < 0.45:
		for side: float in [-1.0, 1.0]:
			var spark: Vector2 = center + Vector2(side * ripple_radius * 0.8, -ripple_radius * 0.8)
			draw_rect(Rect2(spark.round(), Vector2(4, 4)), Color(tint, 1.0 - progress / 0.45))
	draw_arc(center, ripple_radius, 0.0, TAU, 48, Color(tint, opacity * 0.85), 3.0)
	var outward: Vector2 = center - Session.PAN_CENTER
	var label_offset := Vector2(0, signf(outward.y) * 56.0)
	if absf(outward.y) < 6.0:
		label_offset = Vector2(signf(outward.x) * 91.0, 0)
	elif _session.next_note < Session.TOTAL_NOTES:
		var next_offset: Vector2 = Session.pan_target(_session.next_note) - center
		if absf(next_offset.x) > 45.0:
			label_offset.x = -signf(next_offset.x) * 51.0
	_draw_judgement(center + label_offset, progress)


func _draw_judgement(center: Vector2, progress: float) -> void:
	var text: String
	match _session.last_judgement:
		Session.Judgement.PERFECT:
			text = "Perfecto"
		Session.Judgement.GOOD:
			text = "Bien"
		Session.Judgement.MISS:
			text = "Fallo"
		_:
			return
	var opacity: float = 1.0 - smoothstep(0.53, 1.0, progress)
	_draw_centered_text(center, text, 30, Color(_judgement_color(progress), opacity), 4)


func _judgement_color(progress: float) -> Color:
	match _session.last_judgement:
		Session.Judgement.PERFECT:
			return GOLD
		Session.Judgement.MISS:
			return GOLD.lerp(RED, clampf(progress * 3.0, 0.0, 1.0))
		_:
			return CREAM


func _draw_target(index: int) -> void:
	var center: Vector2 = Session.pan_target(index)
	var timing_error: float = absf(_session.note_time(index) - _session.elapsed)
	var in_window: bool = timing_error <= _session.note_window(index) + Session.TIMING_EPSILON
	var hovered: bool = Session.is_pan_target_hit(index, _pointer_position)
	var tint: Color = GOLD if in_window else CREAM
	var radius: float = Session.PAN_TARGET_RADIUS
	var ring: float = approach_radius(index)
	if ring > radius:
		draw_arc(center, ring, 0.0, TAU, 64, DARK, 2.0 * PIXEL_SIZE)
		draw_arc(center, ring, 0.0, TAU, 64, tint, PIXEL_SIZE)
	draw_circle(center, radius + 3.0, DARK)
	draw_circle(center, radius, tint)
	draw_circle(center, radius - (5.0 if hovered else 3.0), TARGET_FILL)
	_draw_centered_text(center, str(index - Session.NOTES_PER_HALF + 1), 27, CREAM)


func _draw_centered_text(center: Vector2, label: String, font_size: int, tint: Color, outline: int = 0) -> void:
	var width: float = NUMBER_FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	var baseline: float = (NUMBER_FONT.get_ascent(font_size) - NUMBER_FONT.get_descent(font_size)) / 2.0
	var baseline_position: Vector2 = (center + Vector2(-width / 2.0, baseline)).round()
	if outline > 0:
		draw_string_outline(NUMBER_FONT, baseline_position, label, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
			font_size, outline, Color(DARK, tint.a))
	draw_string(NUMBER_FONT, baseline_position, label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, tint)


func _draw_tool(texture: Texture2D, anchor: Vector2, scale_factor: float, point: Vector2) -> void:
	var origin: Vector2 = (point - anchor * scale_factor).round()
	draw_texture_rect(texture, Rect2(origin, texture.get_size() * scale_factor), false)


func _draw_impact(at: Vector2, progress: float, color: Color, scatter: bool) -> void:
	var tint := Color(color, 1.0 - progress)
	var directions: Array[Vector2] = [Vector2(-1, -0.5), Vector2(-0.2, -1), Vector2(0.8, -0.8)]
	for direction: Vector2 in directions:
		var start: Vector2 = (at + direction * (5.0 + 17.0 * progress)).round()
		var finish: Vector2 = (start + direction * (6.0 if scatter else 3.0)).round()
		draw_line(start, finish, tint, 3.0)
