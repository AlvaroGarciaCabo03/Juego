extends Control
## Rhythm lanes and cash register, positioned alongside the first-person artwork.

signal start_requested
signal settle_requested
signal strike_requested(hit: Session.Hit)
signal upgrade_requested(upgrade: int, level: int)

const Session := preload("res://scripts/game_session.gd")
const TEXT := Color("f6dfb1")
const GOLD := Color("ffc569")
const SUCCESS := Color("d5e59d")
const MISS_COLOR := Color("ff9c88")
const LEFT_COLOR := Color("8bddcf")
const RIGHT_COLOR := Color("ffa589")
const PREVIEW_SECONDS: float = 2.0
const MARKER_X: float = 44.0
const COUNT_UNITS: Array[String] = ["", "k", "M", "G", "T", "P"]

var _session: Session
var _station: int = Session.Station.BOARD

@onready var action_button: Button = %Action
@onready var _money: Label = %Money
@onready var _heading: Label = %Heading
@onready var _activity: Label = %Activity
@onready var _track: Control = %Track
@onready var _feedback: Label = %Feedback
@onready var _chop: Button = %Chop
@onready var _pan_controls: HBoxContainer = %PanControls
@onready var _left: Button = %Left
@onready var _right: Button = %Right
@onready var _work_area: Button = %WorkArea
@onready var _status: Label = %Status
@onready var _save_warning: Label = %SaveWarning
@onready var _shop: PanelContainer = %Shop
@onready var _branches: Array[VBoxContainer] = [%Knife, %Pan, %Dishes]


func _ready() -> void:
	action_button.pressed.connect(_request_action)
	_chop.pressed.connect(strike_requested.emit.bind(Session.Hit.CUT))
	_work_area.pressed.connect(strike_requested.emit.bind(Session.Hit.CUT))
	_left.pressed.connect(strike_requested.emit.bind(Session.Hit.LEFT))
	_right.pressed.connect(strike_requested.emit.bind(Session.Hit.RIGHT))
	_track.draw.connect(_draw_track)
	for upgrade: int in range(_branches.size()):
		_branch_button(upgrade, 1).pressed.connect(upgrade_requested.emit.bind(upgrade, 1))
		_branch_button(upgrade, 2).pressed.connect(upgrade_requested.emit.bind(upgrade, 2))


func bind_session(session: Session) -> void:
	_session = session
	_session.changed.connect(_refresh)
	_session.clock_changed.connect(_refresh_clock)
	_refresh()


func show_station(station: int) -> void:
	_station = station
	_refresh()


func focus_primary() -> void:
	if action_button.visible:
		action_button.grab_focus()
	elif _chop.visible and not _chop.disabled:
		_chop.grab_focus()
	elif _pan_controls.visible:
		_left.grab_focus()


func _refresh() -> void:
	_money.text = _short_count(_session.money)
	_money.tooltip_text = "%d monedas" % _session.money
	_save_warning.visible = _session.save_error != OK
	_shop.visible = _station == Session.Station.CUSTOMER and _session.phase == Session.Phase.RESULT
	if _shop.visible:
		_refresh_shop()

	var counting: bool = _session.phase == Session.Phase.COUNT_IN
	var chopping: bool = _session.phase == Session.Phase.KNIFE
	var cooking: bool = _session.phase == Session.Phase.PAN
	_track.visible = counting or chopping or cooking
	_feedback.visible = _track.visible
	_chop.visible = counting or chopping
	_chop.disabled = counting
	_pan_controls.visible = cooking
	_work_area.visible = chopping
	action_button.hide()

	match _session.phase:
		Session.Phase.IDLE:
			_heading.text = "Jornada rítmica"
			_activity.text = "Tabla: Espacio o clic.\nSartén: A y D o clic."
			_status.text = "Pulsa al llegar a la línea dorada."
			if _station == Session.Station.BOARD:
				_show_action("Empezar jornada")
			else:
				_status.text = "Ve a Tabla para empezar."
		Session.Phase.COUNT_IN:
			_heading.text = "Prepárate"
			_activity.text = "Escucha el compás de entrada."
		Session.Phase.KNIFE:
			_heading.text = "1 de 2 · Preparación"
			_activity.text = "Corta al llegar a la línea dorada."
		Session.Phase.PAN:
			_heading.text = "2 de 2 · Cocción"
			_activity.text = "Alterna izquierda y derecha al compás."
		Session.Phase.SERVICE:
			_show_result()
			_show_action("Servir y cobrar")
		Session.Phase.RESULT:
			if _station == Session.Station.CUSTOMER:
				_show_result()
				_show_action("Siguiente jornada")
			else:
				_heading.text = "Jornada cerrada"
				_activity.text = "Ve a Cliente para ver el resultado y las mejoras."
				_status.text = ""
	_refresh_clock()


func _refresh_clock() -> void:
	if not _session.is_playing():
		return

	_track.queue_redraw()
	var beat: int = floori(_session.elapsed / Session.BEAT_SECONDS)
	if _session.phase == Session.Phase.COUNT_IN:
		_feedback.text = "Entrada · %d" % maxi(Session.COUNT_BEATS - beat, 1)
		_feedback.modulate = GOLD
		_status.text = "Próximo turno · Tabla"
		return

	_feedback.text = ""
	if _session.elapsed - _session.judgement_time <= 0.55:
		match _session.last_judgement:
			Session.Judgement.PERFECT:
				_feedback.text = "Perfecto  +2"
				_feedback.modulate = SUCCESS
			Session.Judgement.GOOD:
				_feedback.text = "Bien  +1"
				_feedback.modulate = TEXT
			Session.Judgement.MISS:
				_feedback.text = "Fallo"
				_feedback.modulate = MISS_COLOR

	var is_knife: bool = _session.phase == Session.Phase.KNIFE
	var start_beat: int = Session.COUNT_BEATS if is_knife else Session.PAN_BEAT
	var points: int = _session.knife_points if is_knife else _session.pan_points
	_status.text = "%d/%d puntos   ·   Pulso %d/%d" % [
		points, Session.MAX_POINTS, beat - start_beat + 1, Session.HALF_BEATS,
	]


func _draw_track() -> void:
	if not is_instance_valid(_session) or not _session.is_playing():
		return

	var two_lanes: bool = _session.phase == Session.Phase.PAN
	var height: float = _track.size.y
	var width: float = _track.size.x
	var lane_height: float = floorf((height - 4.0) / 2.0) if two_lanes else height - 12.0
	var top: float = 0.0 if two_lanes else 6.0
	var speed: float = (width - MARKER_X - 9.0) / PREVIEW_SECONDS
	var note_window: float = _session.note_window(Session.NOTES_PER_HALF if two_lanes else 0)
	var window_width: float = ceilf(note_window * speed)
	var pulsing: bool = fposmod(_session.elapsed, Session.BEAT_SECONDS) < 0.13
	var marker_color: Color = GOLD if pulsing else Color("bd8c52")

	_draw_lane(top, lane_height, width, window_width, marker_color, "A" if two_lanes else "•")
	if two_lanes:
		_draw_lane(top + lane_height + 4.0, lane_height, width, window_width, marker_color, "D")

	var first: int = maxi(_session.next_note, Session.NOTES_PER_HALF) if two_lanes else _session.next_note
	var finish: int = Session.TOTAL_NOTES if two_lanes else Session.NOTES_PER_HALF
	for index: int in range(first, finish):
		var approach: float = _session.note_time(index) - _session.elapsed
		if approach > PREVIEW_SECONDS:
			break
		var input: Session.Hit = _session.note_hit(index)
		var x: float = roundf(MARKER_X + approach * speed)
		var lane_top: float = top
		var color: Color = TEXT
		if input == Session.Hit.LEFT:
			color = LEFT_COLOR
		elif input == Session.Hit.RIGHT:
			lane_top += lane_height + 4.0
			color = RIGHT_COLOR
		var note := Rect2(x - 6.0, lane_top + 5.0, 12.0, lane_height - 10.0)
		_track.draw_rect(note.grow(2.0), Color("17100c"))
		_track.draw_rect(note, color)

	# A short flash at the fixed point follows successful inputs.
	if _session.last_judgement in [Session.Judgement.PERFECT, Session.Judgement.GOOD]:
		if _session.elapsed - _session.judgement_time <= 0.12:
			_track.draw_rect(Rect2(MARKER_X - 3.0, top, 6.0, height - top * 2.0), SUCCESS)


func _draw_lane(top: float, height: float, width: float, window_width: float, marker: Color, key: String) -> void:
	_track.draw_rect(Rect2(0, top, width, height), Color("332016"))
	_track.draw_rect(Rect2(0, top, 25.0, height), Color("261811"))
	_track.draw_rect(Rect2(MARKER_X - window_width, top, window_width * 2.0, height), Color("543627"))
	_track.draw_rect(Rect2(MARKER_X - 1.0, top, 2.0, height), marker)
	_track.draw_string(get_theme_default_font(), Vector2(6.0, floorf(top + height / 2.0 + 5.0)), key, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, TEXT)


func _show_result() -> void:
	var result: Dictionary = _session.result()
	_heading.text = "Cierre de jornada"
	_activity.text = "Tabla %d/%d   ·   Sartén %d/%d\n%d platos   ·   %d monedas" % [
		result["knife_points"], Session.MAX_POINTS, result["pan_points"], Session.MAX_POINTS,
		result["dishes"], result["income"],
	]
	_status.text = "Propina: +%d monedas" % result["tip"] if int(result["tip"]) > 0 else ""


func _show_action(label: String) -> void:
	action_button.text = label
	action_button.show()


func _refresh_shop() -> void:
	for upgrade: int in range(_branches.size()):
		var current: int = _session.upgrade_levels[upgrade]
		for level: int in range(1, Session.UPGRADE_LEVELS + 1):
			var button: Button = _branch_button(upgrade, level)
			var cost: int = _session.upgrade_cost(upgrade, level)
			var name_at_level: String = "I" if level == 1 else "II"
			button.disabled = level != current + 1 or cost > _session.money
			if level <= current:
				button.text = "%s · Hecho" % name_at_level
				button.tooltip_text = "Adquirido"
			elif level > current + 1:
				button.text = "%s · %d" % [name_at_level, cost]
				button.tooltip_text = "Requiere el nivel I · %d monedas" % cost
			else:
				button.text = "%s · %d" % [name_at_level, cost]
				button.tooltip_text = "%d monedas" % cost
				if button.disabled:
					button.tooltip_text += " · Faltan %d" % (cost - _session.money)

		var effect: Label = _branches[upgrade].get_node("Effect")
		var level_shown: int = mini(current + 1, Session.UPGRADE_LEVELS)
		if upgrade == Session.Upgrade.DISHES:
			effect.text = "%d por plato" % (Session.PRICE_PER_DISH + level_shown * Session.DISH_BONUS)
		else:
			effect.text = "Bien ±%d ms" % roundi((Session.GOOD_WINDOW + level_shown * Session.WINDOW_BONUS) * 1000.0)


func _branch_button(upgrade: int, level: int) -> Button:
	var branch: VBoxContainer = _branches[upgrade]
	return branch.get_node("First" if level == 1 else "Second")


func _short_count(amount: int) -> String:
	if amount < 10000:
		return str(amount)
	var unit: int = 0
	var scaled: float = float(amount)
	while scaled >= 1000.0 and unit < COUNT_UNITS.size() - 1:
		scaled /= 1000.0
		unit += 1
	return "%d%s" % [floori(scaled), COUNT_UNITS[unit]]


func _request_action() -> void:
	if _session.phase == Session.Phase.SERVICE:
		settle_requested.emit()
	elif _session.phase in [Session.Phase.IDLE, Session.Phase.RESULT]:
		start_requested.emit()
