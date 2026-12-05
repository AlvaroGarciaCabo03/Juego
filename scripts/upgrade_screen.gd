extends Control
## Post-service ledger and upgrade tree for the rhythm game.

signal start_requested
signal upgrade_requested(upgrade: Session.Upgrade, level: int)

const Session := preload("res://scripts/game_session.gd")
const GOLD := Color("f6c37c")
const OWNED := Color("b0d999")
const LOCKED := Color("aab8ac")
const MISSING := Color("f2b28f")
const BRANCH_COLORS: Array[Color] = [Color("a2d4c3"), Color("edb099"), Color("e9ca91")]
const COUNT_UNITS: Array[String] = ["", "k", "M", "G", "T", "P"]

var _session: Session

@onready var next_shift: Button = %NextShift
@onready var _board: Control = %Board
@onready var _branch_layout: HBoxContainer = $Board/Branches
@onready var _branches: Array[Control] = [%Knife, %Pan, %Dishes]
@onready var _wallet: Label = %Wallet
@onready var _summary: Label = %Summary
@onready var _scores: Label = %Scores
@onready var _save_warning: Label = %SaveWarning


func _ready() -> void:
	next_shift.pressed.connect(start_requested.emit)
	_board.draw.connect(_draw_board)
	_branch_layout.sort_children.connect(_board.queue_redraw)
	visibility_changed.connect(_board.queue_redraw)
	for upgrade: int in range(_branches.size()):
		for level: int in range(1, Session.UPGRADE_LEVELS + 1):
			var card: Button = _card(upgrade, level)
			var title: Label = card.get_node("Level")
			title.text = "Nivel I" if level == 1 else "Nivel II"
			card.pressed.connect(upgrade_requested.emit.bind(upgrade, level))


func bind_session(session: Session) -> void:
	_session = session
	_session.changed.connect(_refresh)
	_refresh()


func focus_primary() -> void:
	next_shift.grab_focus()


func _refresh() -> void:
	if _session.phase != Session.Phase.RESULT:
		return

	var result: Dictionary = _session.result()
	var dishes: int = int(result["dishes"])
	var income: int = int(result["income"])
	var tip: int = int(result["tip"])
	_summary.text = "Jornada %d   ·   %d %s   ·   +%d monedas" % [
		_session.shifts, dishes, "plato" if dishes == 1 else "platos", income,
	]
	if tip > 0:
		_summary.text += "   ·   %d de propina incluida" % tip
	_scores.text = "Tabla %d/%d   ·   Sartén %d/%d" % [
		result["knife_points"], Session.MAX_POINTS, result["pan_points"], Session.MAX_POINTS,
	]
	_wallet.text = _short_count(_session.money)
	_wallet.tooltip_text = "%d monedas" % _session.money
	_save_warning.visible = _session.save_error != OK

	var previous_focus := get_viewport().gui_get_focus_owner() as Button
	for upgrade: int in range(_branches.size()):
		for level: int in range(1, Session.UPGRADE_LEVELS + 1):
			_refresh_card(upgrade, level)
	if previous_focus != null and previous_focus.disabled and is_ancestor_of(previous_focus):
		focus_primary()
	_board.queue_redraw()


func _refresh_card(upgrade: int, level: int) -> void:
	var button: Button = _card(upgrade, level)
	var title: Label = button.get_node("Level")
	var price: Label = button.get_node("Price")
	var effect: Label = button.get_node("Effect")
	var status: Label = button.get_node("Status")
	var owned_level: int = _session.upgrade_levels[upgrade]
	var cost: int = _session.upgrade_cost(upgrade, level)
	var state_color: Color = GOLD

	price.text = "%d monedas" % cost
	if upgrade == Session.Upgrade.DISHES:
		effect.text = "%d monedas por plato" % (Session.PRICE_PER_DISH + level * Session.DISH_BONUS)
	else:
		var window_ms: int = roundi((Session.GOOD_WINDOW + level * Session.WINDOW_BONUS) * 1000.0)
		effect.text = "Ventana «Bien» de ±%d ms" % window_ms

	button.disabled = level != owned_level + 1 or cost > _session.money
	button.focus_mode = Control.FOCUS_NONE if button.disabled else Control.FOCUS_ALL
	button.theme_type_variation = &"OwnedCard" if level <= owned_level else &"UpgradeCard"
	if level <= owned_level:
		status.text = "Adquirido"
		state_color = OWNED
	elif level > owned_level + 1:
		status.text = "Requiere nivel I"
		state_color = LOCKED
	elif cost > _session.money:
		var missing: int = cost - _session.money
		status.text = "Falta 1 moneda" if missing == 1 else "Faltan %d monedas" % missing
		state_color = MISSING
	else:
		status.text = "Comprar"
	status.add_theme_color_override("font_color", state_color)
	var branch_title: Label = _branches[upgrade].get_node("Title")
	button.accessibility_name = "%s, %s" % [branch_title.text, title.text]
	button.accessibility_description = "%s · %s · %s" % [price.text, effect.text, status.text]


func _card(upgrade: int, level: int) -> Button:
	return _branches[upgrade].get_node("First" if level == 1 else "Second")


func _draw_board() -> void:
	if _branches.front().size.x <= 0.0:
		return
	var origin: Vector2 = _board.get_global_rect().position
	var first_center: float = floorf(_branches.front().get_global_rect().get_center().x - origin.x)
	var last_center: float = floorf(_branches.back().get_global_rect().get_center().x - origin.x)
	var center: float = floorf(_board.size.x / 2.0)
	var line_y: float = 23.0
	var thread := Color("9c8a61")
	_board.draw_rect(Rect2(center - 2, 0, 4, line_y), thread)
	_board.draw_rect(Rect2(first_center, line_y - 1, last_center - first_center, 2), thread)
	_board.draw_rect(Rect2(center - 5, 0, 10, 4), GOLD)

	for upgrade: int in range(_branches.size()):
		var rect: Rect2 = _branches[upgrade].get_global_rect()
		rect.position -= origin
		var x: float = floorf(rect.get_center().x)
		var first: Rect2 = _card(upgrade, 1).get_global_rect()
		var second: Rect2 = _card(upgrade, 2).get_global_rect()
		var color: Color = BRANCH_COLORS[upgrade]
		var first_owned: bool = _session != null and _session.upgrade_levels[upgrade] > 0
		var link_color: Color = color if first_owned else Color("56695d")
		_board.draw_rect(rect, Color("202e29"))
		_board.draw_rect(rect, Color("40534a"), false, 1.0)
		_board.draw_rect(Rect2(x - 1, line_y, 2, rect.position.y - line_y + 7), thread)
		_board.draw_rect(Rect2(x - 4, rect.position.y + 5, 8, 4), color)
		_board.draw_rect(Rect2(x - 2, first.end.y - origin.y, 4, second.position.y - first.end.y), link_color)
		_board.draw_rect(Rect2(x - 5, (first.end.y + second.position.y) * 0.5 - origin.y - 2, 10, 4), link_color)


func _short_count(amount: int) -> String:
	if amount < 10000:
		return str(amount)
	var unit: int = 0
	var scaled: float = float(amount)
	while scaled >= 1000.0 and unit < COUNT_UNITS.size() - 1:
		scaled /= 1000.0
		unit += 1
	return "%d%s" % [floori(scaled), COUNT_UNITS[unit]]
