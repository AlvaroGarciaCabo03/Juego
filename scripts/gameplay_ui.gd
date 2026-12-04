extends Control
## Presents the current order on the edge of each station.

signal action_requested(action: Session.Action)
signal upgrade_requested(upgrade: int)
signal navigation_focus_requested

const Session := preload("res://scripts/game_session.gd")
const DETAIL_COLOR := Color("e6c691")
const SUCCESS_COLOR := Color("d5e59d")
const COUNT_UNITS: Array[String] = ["", "k", "M", "G", "T", "P"]
const ACTION_TEXT: Dictionary = {
	Session.Action.ACCEPT: "Aceptar pedido",
	Session.Action.CUT: "Cortar",
	Session.Action.COOK: "Empezar a cocinar",
	Session.Action.TURN: "Dar la vuelta",
	Session.Action.SERVE: "Servir",
}

var _session: Session
var _station: int = Session.Station.BOARD
var _next_action: Session.Action = Session.Action.NONE
var _bar_fill: StyleBoxFlat

@onready var action_button: Button = %Action
@onready var _hotspot: Button = %WorkArea
@onready var _money: Label = %Money
@onready var _dish: Label = %Dish
@onready var _activity: Label = %Activity
@onready var _bar: ProgressBar = %Progress
@onready var _turn_window: ColorRect = %TurnWindow
@onready var _journey: Label = %Journey
@onready var _unlock: Label = %Unlock
@onready var _save_warning: Label = %SaveWarning
@onready var _shop: PanelContainer = %Shop
@onready var _upgrade_buttons: Array[Button] = [%Knife, %Pan, %Dishes]


func _ready() -> void:
	_bar_fill = _bar.get_theme_stylebox("fill").duplicate() as StyleBoxFlat
	_bar.add_theme_stylebox_override("fill", _bar_fill)
	_turn_window.anchor_left = Session.TURN_START
	_turn_window.anchor_right = Session.TURN_END
	action_button.pressed.connect(_request_action)
	_hotspot.pressed.connect(_request_action)
	for index: int in range(_upgrade_buttons.size()):
		_upgrade_buttons[index].pressed.connect(upgrade_requested.emit.bind(index))


func bind_session(session: Session) -> void:
	_session = session
	_session.changed.connect(_refresh)
	_session.cooking_progress_changed.connect(_refresh_cooking)
	_refresh()


func show_station(station: int) -> void:
	_station = station
	_refresh()


func _refresh() -> void:
	var order: Dictionary = _session.recipe()
	_dish.text = String(order["name"])
	_money.text = _short_count(_session.money)
	_money.tooltip_text = "%d monedas" % _session.money
	_journey.text = "%s/%d platos" % [_short_count(_session.served), Session.JOURNEY_GOAL]
	_journey.modulate = Color.WHITE
	if _session.served >= Session.JOURNEY_GOAL:
		_journey.text = "%s platos · Meta cumplida" % _short_count(_session.served)
		_journey.modulate = SUCCESS_COLOR

	if _session.served < Session.MUSHROOM_UNLOCK:
		_unlock.text = _unlock_text("Setas", Session.MUSHROOM_UNLOCK - _session.served)
	elif _session.served < Session.RICE_UNLOCK:
		_unlock.text = _unlock_text("Arroz", Session.RICE_UNLOCK - _session.served)
	else:
		_unlock.text = ""
	_unlock.visible = not _unlock.text.is_empty()

	_shop.visible = _station == Session.Station.CUSTOMER and _session.phase == Session.Phase.OFFER
	if _shop.visible:
		_refresh_shop()

	_bar.visible = _session.phase in [Session.Phase.PREP, Session.Phase.COOKING]
	_turn_window.visible = _session.phase == Session.Phase.COOKING
	_save_warning.visible = _session.save_error != OK

	if _session.phase == Session.Phase.COOKING:
		_refresh_cooking()
		return

	match _session.phase:
		Session.Phase.OFFER:
			_activity.text = "Hay alguien en el mostrador.\nVe a Cliente."
			if _station == Session.Station.CUSTOMER:
				_activity.text = "%d monedas por el pedido" % _session.payment()
				if _session.last_payment > 0:
					_activity.text += "\nÚltimo cobro: +%d monedas" % _session.last_payment
		Session.Phase.PREP:
			var required: int = int(order["cuts"])
			_bar.value = float(_session.cuts) / required
			_set_progress_color(DETAIL_COLOR)
			_activity.text = "%d/%d cortes" % [_session.cuts, required]
			if _station != Session.Station.BOARD:
				_activity.text += " · Ve a Tabla."
		Session.Phase.CHOPPED:
			_activity.text = "Ingredientes listos" if _station == Session.Station.PAN else "Lleva los ingredientes a Sartén."
		Session.Phase.READY:
			_activity.text = "Plato listo · %d monedas" % _session.payment()
			if _station != Session.Station.CUSTOMER:
				_activity.text = "Plato listo. Ve a Cliente."
	_set_action()


func _refresh_cooking() -> void:
	var seconds_left: int = ceili(_session.cook_seconds() - _session.cook_elapsed)
	var fraction: float = _session.cook_fraction()
	var tip: int = int(_session.recipe()["tip"])
	var instruction: String
	if _session.turned:
		instruction = "Propina asegurada · +%d" % tip
	elif _session.can_turn():
		if _station == Session.Station.PAN:
			instruction = "Voltea ahora: +%d monedas" % tip
		else:
			instruction = "Ve a Sartén para dar la vuelta."
	elif fraction <= Session.TURN_END:
		instruction = "Espera a que la barra se ilumine." if _station == Session.Station.PAN else "Cocinando en Sartén."
	else:
		instruction = "Terminando la cocción."

	_bar.value = fraction
	_set_progress_color(SUCCESS_COLOR if _session.can_turn() or _session.turned else DETAIL_COLOR)
	_activity.text = "%s\nCocción · %d s" % [instruction, seconds_left]
	_save_warning.visible = _session.save_error != OK
	_set_action()


func _set_progress_color(color: Color) -> void:
	if _bar_fill.bg_color != color:
		_bar_fill.bg_color = color


func _set_action() -> void:
	_next_action = _session.action_for_station(_station)
	var show_turn: bool = _station == Session.Station.PAN and _session.phase == Session.Phase.COOKING
	var enabled: bool = _next_action != Session.Action.NONE
	var focused: bool = action_button.has_focus()
	action_button.visible = enabled or show_turn
	action_button.disabled = not enabled
	if action_button.visible:
		action_button.text = ACTION_TEXT[Session.Action.TURN if show_turn else _next_action]
	if focused and not enabled:
		navigation_focus_requested.emit()

	_hotspot.visible = _next_action in [Session.Action.CUT, Session.Action.COOK, Session.Action.TURN]
	if _hotspot.visible:
		var region := Rect2(265, 256, 530, 169) if _station == Session.Station.BOARD else Rect2(310, 226, 398, 218)
		_hotspot.position = region.position
		_hotspot.size = region.size


func _refresh_shop() -> void:
	for upgrade: int in range(_upgrade_buttons.size()):
		var button: Button = _upgrade_buttons[upgrade]
		var level: int = _session.upgrade_levels[upgrade]
		var cost: int = _session.upgrade_cost(upgrade)
		var title: String = Session.UPGRADE_NAMES[upgrade]
		var effect: String = _upgrade_effect(upgrade, level)
		button.disabled = cost == 0 or _session.money < cost
		if cost == 0:
			button.text = "%s · nivel máximo\n%s" % [title, effect]
		else:
			button.text = "%s · %d monedas\n%s" % [title, cost, effect]
			if button.disabled:
				button.text += " · Faltan %d" % (cost - _session.money)


func _upgrade_effect(upgrade: int, level: int) -> String:
	var at_max: bool = level == Session.UPGRADE_LEVELS
	match upgrade:
		Session.Upgrade.KNIFE:
			return "%d cortes por pulsación" % (1 + level) if at_max else "%d → %d cortes" % [1 + level, 2 + level]
		Session.Upgrade.PAN:
			var new_level: int = mini(level + 1, Session.UPGRADE_LEVELS)
			return "−%d %% de tiempo" % roundi(Session.PAN_REDUCTION * new_level * 100.0)
		Session.Upgrade.DISHES:
			return "+%d monedas por plato" % (Session.DISH_BONUS * level) if at_max else "+%d por plato" % (Session.DISH_BONUS * (level + 1))
	return ""


func _short_count(count: int) -> String:
	if count < 10000:
		return str(count)
	var unit: int = 0
	var scaled: float = float(count)
	while scaled >= 1000.0 and unit < COUNT_UNITS.size() - 1:
		scaled /= 1000.0
		unit += 1
	return "%d%s" % [floori(scaled), COUNT_UNITS[unit]]


func _unlock_text(dish: String, remaining: int) -> String:
	var unit: String = "plato" if remaining == 1 else "platos"
	return "%s en %d %s" % [dish, remaining, unit]


func _request_action() -> void:
	if _next_action != Session.Action.NONE:
		action_requested.emit(_next_action)
