extends Control
## Kitchen controls and an independent presentation of the two techniques.

const Session := preload("res://scripts/technique_session.gd")
const Plate := preload("res://scripts/technique_plate.gd")

signal cook_requested(method: Session.Method)
signal buy_requested
signal advance_requested
signal reset_requested

const TEXT := Color("f6e1b4")
const MUTED := Color("c4b798")
const GOLD := Color("ffcc78")
const GREEN := Color("dce7ab")
const DEMO_DURATION: float = 10.0
const DEMO_STARTS: Array[float] = [0.0, 1.55, 4.45, 6.25]

var plate: Plate
var demo_plate: Plate
var demo_elapsed: float = 0.0
var demo_open: bool:
	get:
		return _demo_view.visible

var _session: Session
var _pause_button: Button
var _game_view: Control
var _demo_view: Control
var _phase_label: Label
var _resources: Array[Label] = []
var _action_heading: Label
var _phase_detail: Label
var _plate_title: Label
var _plate_detail: Label
var _plate_credit: Label
var _table: Button
var _pan: Button
var _pan_detail: Label
var _buy: Button
var _hint: Label
var _advance: Button
var _reset: Button
var _sofrito_entry: VBoxContainer
var _summary: VBoxContainer
var _summary_choices: Array[Label] = []
var _summary_payments: Array[Label] = []
var _summary_total: Label
var _demo_button: Button
var _demo_title: Label
var _demo_detail: Label
var _demo_credit: Label
var _demo_progress: ProgressBar
var _demo_replay: Button
var _demo_close: Button
var _demo_step: int = -1


func _ready() -> void:
	theme = _make_theme()
	_build_game_view()
	_build_demo_view()
	_demo_view.hide()
	set_process(false)


func bind_session(session: Session, pause_button: Button) -> void:
	_session = session
	_pause_button = pause_button
	session.changed.connect(_refresh)
	session.cooked.connect(_show_cooked)
	session.ingredients_restored.connect(_show_ingredients)
	session.restarted.connect(_on_restarted)
	_show_ingredients()
	_refresh()
	focus_primary()


func focus_primary() -> void:
	for button: Button in [_buy, _table, _advance, _reset]:
		if _can_focus(button):
			button.grab_focus()
			return


func focus_pan() -> void:
	if _can_focus(_pan):
		_pan.grab_focus()


func _refresh() -> void:
	_resources[0].text = str(_session.coins)
	_resources[1].text = str(_session.portions)
	_resources[2].text = str(_session.turns)
	var shopping: bool = _session.phase == Session.Phase.SHOP
	var trial: bool = _session.phase == Session.Phase.TRIAL
	var round_active: bool = _session.phase == Session.Phase.ROUND
	var finished: bool = _session.phase == Session.Phase.FINISHED
	_table.visible = not finished
	_table.disabled = not _session.can_cook(Session.Method.TABLE)
	_pan.visible = not shopping and not finished
	_pan.disabled = not _session.can_cook(Session.Method.PAN)
	_buy.visible = shopping
	_buy.disabled = not _session.can_buy_pan()
	if _session.knows_sofrito:
		_pan_detail.text = "Sofrito · 2 turnos · +3 monedas"
	elif _session.has_pan:
		_pan_detail.text = "2 turnos · 1 ración"
	else:
		_pan_detail.text = "Se abre tras 2 ensaladas"
	_sofrito_entry.visible = _session.knows_sofrito
	_hint.visible = _session.has_pan and not _session.knows_sofrito and not finished
	_advance.visible = trial or round_active
	_reset.visible = finished
	_summary.visible = finished
	_phase_detail.visible = not finished
	_action_heading.text = "Elige una técnica"
	match _session.phase:
		Session.Phase.LEARNING:
			_phase_label.text = "Aprendizaje"
			_phase_detail.text = "Prepara dos ensaladas para abrir la compra de la sartén (%d/2)." % _session.tutorial_plates
		Session.Phase.SHOP:
			_phase_label.text = "Sartén disponible"
			_action_heading.text = "Compra el utensilio"
			_phase_detail.text = "Ya tienes las 4 monedas para comprar la sartén."
		Session.Phase.TRIAL:
			_phase_label.text = "Prueba opcional"
			_phase_detail.text = "Prueba una técnica con esta ración o empieza la primera ronda."
			if _session.trial_choice != Session.Method.NONE:
				_phase_detail.text = "La primera ronda empieza con 2 raciones y 2 turnos."
			_advance.text = "Empezar ronda 1"
		Session.Phase.ROUND:
			_phase_label.text = "Ronda %d de 2" % (_session.round_index + 1)
			if _session.round_index == 0:
				_phase_detail.text = "Ya puedes pasar de ronda." if _table.disabled else "Cada plato usa 1 ración. Puedes pasar de ronda cuando quieras."
				_advance.text = "Empezar ronda 2"
			else:
				_phase_detail.text = "Ya puedes terminar la ronda." if _table.disabled else "Cada plato usa 1 ración. Puedes terminar la ronda cuando quieras."
				_advance.text = "Terminar ronda 2"
		Session.Phase.FINISHED:
			_phase_label.text = "Partida completada"
			_action_heading.text = "Resumen de las rondas"
			_render_summary()
	if not demo_open:
		_link_game_focus()
		if not _can_focus(get_viewport().gui_get_focus_owner() as Button):
			focus_primary()


func _show_ingredients() -> void:
	plate.reset_plate()
	_plate_title.text = "Ingredientes listos"
	_plate_detail.text = "Cada ración contiene tomate y cebolla."
	_plate_credit.text = ""


func _show_cooked(method: Session.Method, discovered: bool) -> void:
	var recipe: Dictionary = Session.RECIPES[method]
	plate.show_dish(String(recipe["art"]), discovered)
	_plate_title.text = "¡Sofrito descubierto!" if discovered else String(recipe["name"])
	_plate_detail.text = "Receta añadida al recetario." if discovered else _recipe_cost(recipe)
	_plate_credit.text = "+%d monedas" % int(recipe["coins"])


func _recipe_cost(recipe: Dictionary) -> String:
	var turns: int = int(recipe["turns"])
	return "%s · %d %s · 1 ración" % [recipe["tool"], turns, "turno" if turns == 1 else "turnos"]


func _render_summary() -> void:
	var total: int = 0
	for index: int in range(2):
		var dishes := PackedStringArray()
		var earnings: int = 0
		for method: Session.Method in _session.round_choices(index):
			var recipe: Dictionary = Session.RECIPES[method]
			dishes.append(String(recipe["name"]))
			earnings += int(recipe["coins"])
		_summary_choices[index].text = "Ronda %d · %s" % [index + 1, "Sin platos" if dishes.is_empty() else " + ".join(dishes)]
		_summary_payments[index].text = "+%d monedas" % earnings
		total += earnings
	var played_trial: bool = _session.trial_choice != Session.Method.NONE
	var trial_row := _summary_choices[2].get_parent() as HBoxContainer
	trial_row.visible = played_trial
	if played_trial:
		var recipe: Dictionary = Session.RECIPES[_session.trial_choice]
		_summary_choices[2].text = "Prueba opcional · %s" % recipe["name"]
		_summary_payments[2].text = "+%d monedas" % int(recipe["coins"])
	_summary_total.text = "%d monedas ganadas en las rondas" % total


func _open_demo() -> void:
	_game_view.hide()
	_game_view.process_mode = Node.PROCESS_MODE_DISABLED
	_demo_view.show()
	_link_focus([_demo_replay, _demo_close, _pause_button])
	_demo_close.grab_focus()
	_replay_demo()


func _replay_demo() -> void:
	demo_elapsed = 0.0
	_demo_step = 0
	_demo_progress.value = 0.0
	_update_demo_stage()
	set_process(true)


func _close_demo() -> void:
	if not demo_open:
		return
	set_process(false)
	demo_elapsed = 0.0
	_demo_step = -1
	_demo_progress.value = 0.0
	_demo_view.hide()
	demo_plate.reset_plate()
	_game_view.process_mode = Node.PROCESS_MODE_INHERIT
	_game_view.show()
	_link_game_focus()
	_demo_button.grab_focus()


func _on_restarted() -> void:
	_close_demo()
	focus_primary()


func _process(delta: float) -> void:
	demo_elapsed = minf(DEMO_DURATION, demo_elapsed + delta)
	_demo_progress.value = demo_elapsed
	var step: int = DEMO_STARTS.size() - 1
	while demo_elapsed < DEMO_STARTS[step]:
		step -= 1
	if _demo_step != step:
		_demo_step = step
		_update_demo_stage()
	if demo_elapsed >= DEMO_DURATION:
		set_process(false)


func _update_demo_stage() -> void:
	if _demo_step == 0 or _demo_step == 2:
		demo_plate.reset_plate()
		_demo_title.text = "Tomate y cebolla"
		_demo_detail.text = "Una ración para preparar en la tabla."
		if _demo_step == 2:
			_demo_detail.text = "Los mismos ingredientes, esta vez en la sartén."
		_demo_credit.text = ""
		return
	var method: Session.Method = Session.Method.TABLE if _demo_step == 1 else Session.Method.PAN
	var recipe: Dictionary = Session.RECIPES[method]
	demo_plate.show_dish(String(recipe["art"]))
	_demo_title.text = String(recipe["name"])
	_demo_detail.text = _recipe_cost(recipe)
	_demo_credit.text = "+%d monedas" % int(recipe["coins"])


func _can_focus(button: Button) -> bool:
	return is_instance_valid(button) and button.is_visible_in_tree() and not button.disabled


func _link_game_focus() -> void:
	_link_focus([_table, _pan, _buy, _advance, _reset, _demo_button, _pause_button])


func _link_focus(candidates: Array[Button]) -> void:
	var buttons: Array[Button] = []
	for button: Button in candidates:
		if _can_focus(button):
			buttons.append(button)
	for index: int in range(buttons.size()):
		var button: Button = buttons[index]
		var before: NodePath = button.get_path_to(buttons[posmod(index - 1, buttons.size())])
		var after: NodePath = button.get_path_to(buttons[(index + 1) % buttons.size()])
		button.focus_previous = before
		button.focus_next = after
		button.focus_neighbor_top = before
		button.focus_neighbor_bottom = after


func _build_game_view() -> void:
	_game_view = _view("GameView")
	_place(_label(_game_view, "Title", "Tomate y cebolla", 34), Rect2(18, 8, 600, 42))
	_phase_label = _label(_game_view, "Phase", "", 19, GREEN)
	_phase_label.clip_text = true
	_place(_phase_label, Rect2(636, 10, 196, 38))
	_demo_button = _button(_game_view, "OpenDemo", "Modo muestra", _open_demo)
	_place(_demo_button, Rect2(840, 466, 166, 37))
	plate = _mount_plate(_game_view, "Plate")

	var caption := _card(_game_view, "PlateCaption", Rect2(18, 367, 600, 53))
	var caption_line := _row(caption)
	_plate_title = _label(caption_line, "PlateTitle", "", 22)
	_plate_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_plate_credit = _label(caption_line, "PlateCredit", "", 20, GOLD)
	_plate_detail = _label(caption, "PlateDetail", "", 16, MUTED)

	var recipes := _card(_game_view, "RecipeBook", Rect2(18, 427, 600, 75))
	_label(recipes, "RecipeHeading", "Recetario", 19, GREEN)
	var entries := _row(recipes)
	_add_recipe_entry(entries, "Salad", "Ensalada", "Tabla · 1 turno · +2 monedas")
	_sofrito_entry = _add_recipe_entry(entries, "Sofrito", "Sofrito", "Sartén · 2 turnos · +3 monedas")

	var resources := HBoxContainer.new()
	_game_view.add_child(resources)
	_place(resources, Rect2(636, 60, 370, 68))
	resources.add_theme_constant_override("separation", 8)
	for key: String in ["Monedas", "Raciones", "Turnos"]:
		var stats := _card(resources, "%sCard" % key, Rect2())
		var title := _label(stats, "%sTitle" % key, key, 17, MUTED)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var value := _label(stats, key, "0", 29, GOLD if key == "Monedas" else TEXT)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_resources.append(value)

	var actions := _card(_game_view, "Actions", Rect2(636, 140, 370, 308), "ActionCard")
	actions.add_theme_constant_override("separation", 7)
	_action_heading = _label(actions, "ActionHeading", "", 24)
	_phase_detail = _label(actions, "PhaseDetail", "", 18, MUTED)
	_phase_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_phase_detail.custom_minimum_size.y = 42
	_table = _technique_button(actions, "Tabla", "Tabla", cook_requested.emit.bind(Session.Method.TABLE))
	_tool_detail(_table, "Ensalada · 1 turno · +2 monedas")
	_pan = _technique_button(actions, "Sarten", "Sartén", cook_requested.emit.bind(Session.Method.PAN))
	_pan_detail = _tool_detail(_pan, "")
	_buy = _technique_button(actions, "ComprarSarten", "Comprar sartén", buy_requested.emit)
	_tool_detail(_buy, "%d monedas" % Session.PAN_PRICE)
	_hint = _label(actions, "HeatHint", "¿Y si le das calor a esa mezcla?", 18, GREEN)
	_advance = _button(actions, "Avanzar", "", advance_requested.emit, true)

	_summary = VBoxContainer.new()
	_summary.name = "Summary"
	_summary.add_theme_constant_override("separation", 10)
	actions.add_child(_summary)
	for index: int in range(3):
		var ledger_line := _row(_summary)
		var choice := _label(ledger_line, "SummaryChoice%d" % index, "", 18)
		choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_summary_choices.append(choice)
		_summary_payments.append(_label(ledger_line, "SummaryPayment%d" % index, "", 17, GOLD))
	_summary_total = _label(_summary, "SummaryTotal", "", 20, GREEN)
	_reset = _button(actions, "Reiniciar", "Reiniciar partida", reset_requested.emit, true)


func _build_demo_view() -> void:
	_demo_view = _view("DemoView")
	_place(_label(_demo_view, "DemoHeading", "Modo muestra", 34), Rect2(18, 8, 600, 42))
	demo_plate = _mount_plate(_demo_view, "DemoPlate")
	_demo_progress = ProgressBar.new()
	_demo_progress.name = "DemoProgress"
	_demo_progress.max_value = DEMO_DURATION
	_demo_progress.step = 0.0
	_demo_progress.show_percentage = false
	_demo_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_demo_view.add_child(_demo_progress)
	_place(_demo_progress, Rect2(18, 371, 600, 10))

	var viewing := _card(_demo_view, "DemoCaption", Rect2(636, 60, 370, 250), "ActionCard")
	viewing.add_theme_constant_override("separation", 9)
	_demo_title = _label(viewing, "DemoPlateTitle", "", 29)
	_demo_detail = _label(viewing, "DemoPlateDetail", "", 19, MUTED)
	_demo_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_demo_detail.custom_minimum_size.y = 49
	_demo_credit = _label(viewing, "DemoPlateCredit", "", 20, GOLD)
	_demo_replay = _button(viewing, "ReplayDemo", "Repetir muestra", _replay_demo)
	_demo_close = _button(viewing, "CloseDemo", "Volver a la partida", _close_demo, true)


func _view(node_name: String) -> Control:
	var view := Control.new()
	view.name = node_name
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return view


func _mount_plate(parent: Control, node_name: String) -> Plate:
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", _box(Color("2f2119"), Color("a27a4d")))
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(frame)
	_place(frame, Rect2(16, 58, 604, 304))
	var mounted := Plate.new()
	mounted.name = node_name
	mounted.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(mounted)
	_place(mounted, Rect2(18, 60, 600, 300))
	return mounted


func _card(parent: Control, node_name: String, rect: Rect2, variation: StringName = &"PanelContainer") -> VBoxContainer:
	var card := PanelContainer.new()
	card.name = node_name
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.theme_type_variation = variation
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(card)
	_place(card, rect)
	var contents := VBoxContainer.new()
	contents.add_theme_constant_override("separation", 2)
	card.add_child(contents)
	return contents


func _add_recipe_entry(parent: HBoxContainer, node_name: String, title: String, detail: String) -> VBoxContainer:
	var entry := VBoxContainer.new()
	entry.name = node_name
	entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entry.add_theme_constant_override("separation", 0)
	parent.add_child(entry)
	_label(entry, "RecipeName", title, 18)
	_label(entry, "RecipeCost", detail, 15, MUTED)
	return entry


func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	return row


func _label(parent: Control, node_name: String, value: String, font_size: int, color: Color = TEXT) -> Label:
	var label := Label.new()
	label.name = node_name
	label.text = value
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _button(parent: Control, node_name: String, title: String, action: Callable, primary: bool = false) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = title
	button.custom_minimum_size.y = 37
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if primary:
		button.theme_type_variation = &"PrimaryButton"
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _technique_button(parent: Control, node_name: String, title: String, action: Callable) -> Button:
	var button := _button(parent, node_name, title, action)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size.y = 44
	return button


func _tool_detail(button: Button, detail: String) -> Label:
	var label := _label(button, "ToolDetail", detail, 16, MUTED)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.offset_right = -11
	button.draw.connect(func() -> void:
		label.modulate.a = 0.69 if button.disabled else 1.0
	)
	return label


func _place(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size


func _make_theme() -> Theme:
	var ui_theme := Theme.new()
	ui_theme.default_font = preload("res://assets/fonts/PixelifySans.ttf")
	ui_theme.default_font_size = 20
	ui_theme.set_color("font_color", "Button", TEXT)
	ui_theme.set_color("font_hover_color", "Button", Color("fff3d4"))
	ui_theme.set_color("font_focus_color", "Button", Color("fff3d4"))
	ui_theme.set_color("font_pressed_color", "Button", Color("fff3d4"))
	ui_theme.set_color("font_disabled_color", "Button", Color("aa9a7d"))
	ui_theme.set_stylebox("normal", "Button", _box(Color("3b2d23"), Color("896344")))
	ui_theme.set_stylebox("hover", "Button", _box(Color("503823"), Color("d7ac6e")))
	ui_theme.set_stylebox("pressed", "Button", _box(Color("33281e"), GOLD))
	ui_theme.set_stylebox("disabled", "Button", _box(Color("25231d"), Color("4d4333")))
	var focus := _box(Color.TRANSPARENT, GOLD)
	focus.draw_center = false
	focus.set_expand_margin_all(2)
	ui_theme.set_stylebox("focus", "Button", focus)
	ui_theme.set_type_variation("PrimaryButton", "Button")
	ui_theme.set_stylebox("normal", "PrimaryButton", _box(Color("414d2b"), Color("899362")))
	ui_theme.set_stylebox("hover", "PrimaryButton", _box(Color("515e37"), GREEN))
	ui_theme.set_stylebox("pressed", "PrimaryButton", _box(Color("394728"), GREEN))
	ui_theme.set_stylebox("panel", "PanelContainer", _box(Color("26241b"), Color("554a37"), 11, 4))
	ui_theme.set_type_variation("ActionCard", "PanelContainer")
	ui_theme.set_stylebox("panel", "ActionCard", _box(Color("2c291e"), Color("675739"), 13, 12))
	ui_theme.set_stylebox("background", "ProgressBar", _box(Color("24261b"), Color("544b38")))
	ui_theme.set_stylebox("fill", "ProgressBar", _box(Color("c59856"), Color("c59856")))
	return ui_theme


func _box(fill: Color, border: Color, horizontal_margin: float = 10.0, vertical_margin: float = 4.0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(2)
	box.content_margin_left = horizontal_margin
	box.content_margin_right = horizontal_margin
	box.content_margin_top = vertical_margin
	box.content_margin_bottom = vertical_margin
	return box
