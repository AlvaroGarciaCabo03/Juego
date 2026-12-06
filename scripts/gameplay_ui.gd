extends Control
## Knife timing, station instructions and cash register.

signal start_requested
signal settle_requested

const Session := preload("res://scripts/game_session.gd")
const TEXT := Color("f6dfb1")
const GOLD := Color("ffc569")
const SUCCESS := Color("d5e59d")
const MISS_COLOR := Color("ff9c88")
const PREVIEW_SECONDS: float = 2.0
const MARKER_X: float = 44.0
const PULSE_FLASH_SECONDS: float = 0.13
const COUNT_UNITS: Array[String] = ["", "k", "M", "G", "T", "P"]

var _session: Session
var _station: int = Session.Station.BOARD

@onready var action_button: Button = %Action
@onready var _money: Label = %Money
@onready var _station_title: Label = %StationTitle
@onready var _heading: Label = %Heading
@onready var _activity: Label = %Activity
@onready var _track: Control = %Track
@onready var _progress: Control = %Progress
@onready var _pulse: ColorRect = %Pulse
@onready var _feedback: Label = %Feedback
@onready var _status_row: HBoxContainer = %StatusRow
@onready var _status: Label = %Status
@onready var _save_warning: Label = %SaveWarning


func _ready() -> void:
	action_button.pressed.connect(_request_action)
	_track.draw.connect(_draw_track)
	_progress.draw.connect(_draw_progress)


func bind_session(session: Session) -> void:
	_session = session
	_session.changed.connect(_refresh)
	_session.clock_changed.connect(_refresh_clock)
	_refresh()


func show_station(station: int) -> void:
	_station = station
	match _station:
		Session.Station.BOARD:
			_station_title.text = "Preparar"
		Session.Station.PAN:
			_station_title.text = "Cocinar"
		Session.Station.CUSTOMER:
			_station_title.text = "Servir"
	_refresh()


func focus_primary() -> void:
	if action_button.visible:
		action_button.grab_focus()


func _refresh() -> void:
	_money.text = _short_count(_session.money)
	_money.tooltip_text = "%d monedas" % _session.money
	_save_warning.visible = _session.save_error != OK

	var counting: bool = _session.phase == Session.Phase.COUNT_IN
	var chopping: bool = _session.phase == Session.Phase.KNIFE
	var cooking: bool = _session.phase == Session.Phase.PAN
	_track.visible = counting or chopping
	_progress.visible = chopping or cooking
	_pulse.visible = counting or chopping or cooking
	_feedback.visible = chopping
	_status.text = ""
	action_button.hide()

	match _session.phase:
		Session.Phase.IDLE:
			_heading.text = "Jornada rítmica"
			_activity.text = "Tabla · Clic o Espacio\nSartén · Clic al cerrar el aro"
			if _station == Session.Station.BOARD:
				_show_action("Empezar jornada")
			else:
				_status.text = "Ve a Tabla para empezar."
		Session.Phase.COUNT_IN:
			_heading.text = "Prepárate"
			_activity.text = "Escucha el compás."
		Session.Phase.KNIFE:
			_heading.text = "1 de 2 · Cuchillo"
			_activity.text = "Corta en la línea dorada."
		Session.Phase.PAN:
			_heading.text = "2 de 2 · Sartén"
			_activity.text = "Pulsa cuando se cierre el aro."
		Session.Phase.SERVICE:
			_show_result()
			_show_action("Servir y cobrar")
	_refresh_clock()
	_status_row.visible = not _status.text.is_empty()


func _refresh_clock() -> void:
	if not _session.is_playing():
		return

	_track.queue_redraw()
	_progress.queue_redraw()
	var beat: int = floori(_session.elapsed / Session.BEAT_SECONDS)
	_pulse.color = GOLD if _beat_flashing() else Color("66492f")
	if _session.phase == Session.Phase.COUNT_IN:
		_status.text = "Entrada · %d" % maxi(Session.COUNT_BEATS - beat, 1)
		return

	_feedback.text = ""
	var is_knife: bool = _session.phase == Session.Phase.KNIFE
	if is_knife and _session.next_note > 0 and _session.elapsed - _session.judgement_time <= 0.55:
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

	var start_beat: int = Session.COUNT_BEATS if is_knife else Session.PAN_BEAT
	var points: int = _session.knife_points if is_knife else _session.pan_points
	_status.text = "%d/%d pts · Pulso %d/%d" % [
		points, Session.MAX_POINTS, beat - start_beat + 1, Session.HALF_BEATS,
	]


func _beat_flashing() -> bool:
	return fposmod(_session.elapsed, Session.BEAT_SECONDS) < PULSE_FLASH_SECONDS


func _draw_progress() -> void:
	if not is_instance_valid(_session) or not _progress.visible:
		return

	var first_note: int = 0 if _session.phase == Session.Phase.KNIFE else Session.NOTES_PER_HALF
	var completed: int = clampi(_session.next_note - first_note, 0, Session.NOTES_PER_HALF)
	var step: float = _progress.size.x / Session.NOTES_PER_HALF
	for index: int in range(Session.NOTES_PER_HALF):
		var left: float = roundf(index * step)
		var width: float = roundf((index + 1) * step) - left
		var color: Color = GOLD if index < completed else Color("543627")
		_progress.draw_rect(Rect2(left, 0, width - 3.0, _progress.size.y), color)


func _draw_track() -> void:
	if not is_instance_valid(_session) or not _track.visible:
		return

	var height: float = _track.size.y
	var width: float = _track.size.x
	var top: float = 6.0
	var lane_height: float = height - top * 2.0
	var speed: float = (width - MARKER_X - 9.0) / PREVIEW_SECONDS
	var window_width: float = ceilf(_session.note_window(0) * speed)
	var marker_color: Color = GOLD if _beat_flashing() else Color("bd8c52")

	_track.draw_rect(Rect2(0, top, width, lane_height), Color("332016"))
	_track.draw_rect(Rect2(MARKER_X - window_width, top, window_width * 2.0, lane_height), Color("543627"))
	_track.draw_rect(Rect2(MARKER_X - 1.0, top, 2.0, lane_height), marker_color)

	for index: int in range(_session.next_note, Session.NOTES_PER_HALF):
		var approach: float = _session.note_time(index) - _session.elapsed
		if approach > PREVIEW_SECONDS:
			break
		var x: float = roundf(MARKER_X + approach * speed)
		var note := Rect2(x - 6.0, top + 5.0, 12.0, lane_height - 10.0)
		_track.draw_rect(note.grow(2.0), Color("17100c"))
		_track.draw_rect(note, TEXT)

	# A short flash at the fixed point follows successful inputs.
	if _session.last_judgement in [Session.Judgement.PERFECT, Session.Judgement.GOOD]:
		if _session.elapsed - _session.judgement_time <= 0.12:
			_track.draw_rect(Rect2(MARKER_X - 3.0, top, 6.0, height - top * 2.0), SUCCESS)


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
	elif _session.phase == Session.Phase.IDLE:
		start_requested.emit()
