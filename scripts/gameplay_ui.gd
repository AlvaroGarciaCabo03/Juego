extends Control
## Shift instructions and the cash register.

signal start_requested
signal settle_requested

const Session := preload("res://scripts/game_session.gd")
const COUNT_UNITS: Array[String] = ["", "k", "M", "G", "T", "P"]

var _session: Session
var _station: int = Session.Station.BOARD

@onready var action_button: Button = %Action
@onready var _money: Label = %Money
@onready var _station_title: Label = %StationTitle
@onready var _heading: Label = %Heading
@onready var _activity: Label = %Activity
@onready var _order: PanelContainer = $Order
@onready var _status: Label = %Status
@onready var _save_warning: Label = %SaveWarning


func _ready() -> void:
	action_button.pressed.connect(_request_action)


func bind_session(session: Session) -> void:
	_session = session
	_session.changed.connect(_refresh)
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
	_money.text = "%s monedas" % _short_count(_session.money)
	_money.tooltip_text = "%d monedas" % _session.money
	_save_warning.visible = _session.save_error != OK

	var show_register: bool = not _session.is_playing()
	_order.visible = show_register
	_station_title.visible = show_register
	_money.visible = show_register
	_status.hide()
	action_button.hide()
	if not show_register:
		return

	match _session.phase:
		Session.Phase.IDLE:
			_heading.text = "Jornada rítmica"
			_activity.text = "Clic en la zanahoria o Espacio cuando las marcas se junten.\nSartén · Clic al cerrarse el aro"
			if _station == Session.Station.BOARD:
				_show_action("Empezar jornada")
		Session.Phase.SERVICE:
			_show_result()
			_show_action("Servir y cobrar")


func _show_result() -> void:
	var result: Dictionary = _session.result()
	_heading.text = "Cierre de jornada"
	_activity.text = "Tabla %d/%d   ·   Sartén %d/%d\n%d platos   ·   %d monedas" % [
		result["knife_points"], Session.MAX_POINTS, result["pan_points"], Session.MAX_POINTS,
		result["dishes"], result["income"],
	]
	_status.visible = int(result["tip"]) > 0
	_status.text = "Propina: +%d monedas" % result["tip"]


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
