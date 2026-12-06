extends Control
## The interactive tools and timing marks are composited onto the station artwork.

signal cut_requested
signal stir_requested(point: Vector2)

const Session := preload("res://scripts/game_session.gd")
const NUMBER_FONT: Font = preload("res://assets/fonts/PixelifySans.ttf")
const GOLD := Color("ffc569")
const CREAM := Color("fff1c8")
const DARK := Color("301e17")
const TEAL := Color("83e1ce")
const RED := Color("ff9c88")
const APPROACH_SECONDS: float = 1.0
const APPROACH_PADDING: float = 35.0
const KNIFE_LIFT := Vector2(8, -49)
const KNIFE_CONTACT_SECONDS: float = 0.045
const SLICE_SETTLE_SECONDS: float = 0.25
const CARROT_ADVANCE_PER_CUT: float = 9.0
const SLICE_SHADOW := Color(0.21, 0.09, 0.04, 0.29)
const STIR_REACH_SECONDS: float = 0.075
const STIR_SWEEP_SECONDS: float = 0.23
const STIR_RETURN_SECONDS: float = 0.44
const SLICE_OFFSETS: Array[Vector2] = [
	Vector2(-24, 31), Vector2(-45, 37), Vector2(-68, 28), Vector2(-90, 43),
	Vector2(-110, 31), Vector2(-56, 56), Vector2(-82, 61), Vector2(-113, 55),
]

static var _board_surface := PackedVector2Array([
	Vector2(275, 259), Vector2(739, 259), Vector2(804, 410),
	Vector2(804, 438), Vector2(226, 438), Vector2(228, 410),
])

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
var _stir_target := Vector2.ZERO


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
	_stir_started = _session.elapsed
	_stir_target = Session.pan_target(index)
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
		return spoon_rest.lerp(_stir_target, smoothstep(0.0, STIR_REACH_SECONDS, age))
	var sweep: float = smoothstep(STIR_REACH_SECONDS, STIR_SWEEP_SECONDS, age)
	var radii: Vector2 = Session.PAN_FOOD_RADII
	var orbit: Vector2 = (_stir_target - Session.PAN_CENTER) / radii
	var point: Vector2 = Session.PAN_CENTER + orbit.rotated(0.85 * sweep) * radii
	return point.lerp(spoon_rest, smoothstep(STIR_SWEEP_SECONDS, STIR_RETURN_SECONDS, age))


func approach_radius(index: int) -> float:
	var seconds_left: float = _session.note_time(index) - _session.elapsed
	return Session.PAN_TARGET_RADIUS + APPROACH_PADDING * clampf(seconds_left / APPROACH_SECONDS, 0.0, 1.0)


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
		return Geometry2D.is_point_in_polygon(point, _board_surface)
	if _session.phase == Session.Phase.PAN and _session.next_note < Session.TOTAL_NOTES:
		return Session.is_over_pan(point) or Session.is_pan_target_hit(_session.next_note, point)
	return false


func _gui_input(event: InputEvent) -> void:
	if event is not InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if not event.pressed or not _has_point(event.position):
		return
	if _session.phase == Session.Phase.KNIFE:
		cut_requested.emit()
	elif _session.phase == Session.Phase.PAN:
		stir_requested.emit(event.position)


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


func _draw_carrot(slices: int) -> void:
	if not carrot_texture or not carrot_region.has_area():
		return

	# Keep the freshly cut end under the blade and slide the rest forward.
	var width: float = carrot_size.x - slices * CARROT_ADVANCE_PER_CUT
	var source: Rect2 = carrot_region
	source.size.x *= width / carrot_size.x
	var origin: Vector2 = (cut_contact + Vector2(-width, 5.0 - carrot_size.y)).round()
	draw_texture_rect_region(carrot_texture, Rect2(origin, Vector2(width, carrot_size.y)), source)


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

	var next: int = _session.next_note
	if next < Session.TOTAL_NOTES and _session.note_time(next) - _session.elapsed <= APPROACH_SECONDS:
		_draw_target(next)

	var stir_age: float = _session.elapsed - _stir_started
	if _stir_started >= 0.0 and stir_age >= STIR_REACH_SECONDS and stir_age < STIR_SWEEP_SECONDS:
		var progress: float = inverse_lerp(STIR_REACH_SECONDS, STIR_SWEEP_SECONDS, stir_age)
		_draw_impact(spoon_bowl_position(), progress, TEAL, true)
	if next > Session.NOTES_PER_HALF and _session.last_judgement == Session.Judgement.MISS:
		var miss_age: float = _session.elapsed - _session.judgement_time
		if miss_age < 0.22:
			var center: Vector2 = Session.pan_target(next - 1)
			var tint := Color(RED, 1.0 - miss_age / 0.22)
			draw_arc(center, Session.PAN_TARGET_RADIUS, 0.0, TAU, 40, tint, 3.0, true)


func _draw_target(index: int) -> void:
	var center: Vector2 = Session.pan_target(index)
	var timing_error: float = absf(_session.note_time(index) - _session.elapsed)
	var in_window: bool = timing_error <= _session.note_window(index) + Session.TIMING_EPSILON
	var tint: Color = GOLD if in_window else TEAL
	var radius: float = Session.PAN_TARGET_RADIUS
	draw_circle(center, radius + 3.0, DARK, true, -1.0, true)
	draw_circle(center, radius, Color("386759") if in_window else Color("23564f"), true, -1.0, true)
	draw_arc(center, radius - 1.5, 0.0, TAU, 40, tint, 3.0, true)
	var ring: float = approach_radius(index)
	if ring > radius:
		draw_arc(center, ring, 0.0, TAU, 64, DARK, 6.0, true)
		draw_arc(center, ring, 0.0, TAU, 64, CREAM, 3.0, true)
	var label: String = str(index - Session.NOTES_PER_HALF + 1)
	var font_size: int = 24
	var width: float = NUMBER_FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	var baseline: float = (NUMBER_FONT.get_ascent(font_size) - NUMBER_FONT.get_descent(font_size)) / 2.0
	draw_string(NUMBER_FONT, (center + Vector2(-width / 2.0, baseline)).round(), label,
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, CREAM)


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
