extends CanvasLayer
## Always processes so Escape, buttons and settings still work while the kitchen pauses.
var overlay: ColorRect
var pages: Dictionary = {}
var page: String = "pause"
var launcher: Button
var previous_focus: Control
var sliders: Dictionary = {}
var toggles: Dictionary = {}
var value_labels: Dictionary = {}
var notice: Label
var syncing: bool = false

func _ready() -> void:
	_build_ui()
	_sync_settings()
	_apply_motion()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		if not overlay.visible:
			open_pause()
		elif page != "pause":
			_show_page("pause")
		else:
			resume_game()
		get_viewport().set_input_as_handled()

func open_pause() -> void:
	previous_focus = get_viewport().gui_get_focus_owner()
	get_tree().paused = true
	overlay.show()
	launcher.hide()
	_show_page("pause")

func resume_game() -> void:
	overlay.hide()
	launcher.show()
	get_tree().paused = false
	if is_instance_valid(previous_focus) and previous_focus.is_visible_in_tree():
		previous_focus.grab_focus()
	else:
		launcher.grab_focus()

func _show_page(next_page: String) -> void:
	page = next_page
	for key: String in pages:
		pages[key].visible = key == page
	# Keep keyboard focus inside the visible page, including while gameplay pauses.
	var focusables: Array[Control] = []
	for child: Node in pages[page].find_children("*", "Control", true, false):
		var control := child as Control
		if control.focus_mode == Control.FOCUS_ALL and control.is_visible_in_tree():
			focusables.append(control)
	for index: int in range(focusables.size()):
		var control: Control = focusables[index]
		var before: NodePath = control.get_path_to(focusables[(index - 1 + focusables.size()) % focusables.size()])
		var after: NodePath = control.get_path_to(focusables[(index + 1) % focusables.size()])
		control.focus_previous = before
		control.focus_next = after
		control.focus_neighbor_top = before
		control.focus_neighbor_bottom = after
	var first: Control = pages[page].find_child("First", true, false) as Control
	if first:
		first.grab_focus()

func _box(fill: Color, border: Color, width: int = 2) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(width)
	box.content_margin_left = 18
	box.content_margin_right = 18
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	return box

func _build_ui() -> void:
	var ui_theme := Theme.new()
	var pixel_font: FontFile = load("res://assets/fonts/PixelifySans.ttf") as FontFile
	pixel_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	ui_theme.default_font = pixel_font
	ui_theme.default_font_size = 20
	ui_theme.set_color("font_color", "Label", Color("f6dfb1"))
	ui_theme.set_color("font_color", "Button", Color("f6dfb1"))
	ui_theme.set_color("font_hover_color", "Button", Color("fff3cc"))
	ui_theme.set_color("font_color", "CheckButton", Color("f6dfb1"))
	ui_theme.set_stylebox("normal", "Button", _box(Color("553322"), Color("a96d36")))
	ui_theme.set_stylebox("hover", "Button", _box(Color("754525"), Color("efbb62")))
	ui_theme.set_stylebox("pressed", "Button", _box(Color("39261e"), Color("efbb62")))
	ui_theme.set_stylebox("focus", "Button", _box(Color(0, 0, 0, 0), Color("ffda86"), 3))
	var controls := Control.new()
	controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls.theme = ui_theme
	add_child(controls)
	launcher = Button.new()
	launcher.name = "PauseButton"
	launcher.text = ""
	launcher.icon = load("res://assets/ui/gear.svg") as Texture2D
	launcher.expand_icon = true
	launcher.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	launcher.add_theme_constant_override("icon_max_width", 28)
	launcher.tooltip_text = "Pausa y ajustes (Esc)"
	launcher.accessibility_name = "Pausa y ajustes"
	launcher.accessibility_description = "Abrir el menú de pausa. Atajo: Escape."
	launcher.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	launcher.custom_minimum_size = Vector2(44, 44)
	launcher.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	launcher.offset_left = -190
	launcher.offset_right = -146
	launcher.offset_top = 14
	launcher.offset_bottom = 58
	for style_name: String in ["normal", "hover", "pressed", "focus"]:
		var style: StyleBox = ui_theme.get_stylebox(style_name, "Button").duplicate()
		style.content_margin_left = 6
		style.content_margin_right = 6
		style.content_margin_top = 6
		style.content_margin_bottom = 6
		launcher.add_theme_stylebox_override(style_name, style)
	launcher.pressed.connect(open_pause)
	controls.add_child(launcher)
	overlay = ColorRect.new()
	overlay.name = "Overlay"
	overlay.color = Color(0.06, 0.035, 0.02, 0.77)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	controls.add_child(overlay)
	overlay.hide()
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(520, 0)
	panel.add_theme_stylebox_override("panel", _box(Color("2f211c"), Color("cb9654"), 4))
	center.add_child(panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 14)
	panel.add_child(stack)
	for key: String in ["pause", "settings", "quit"]:
		var content := VBoxContainer.new()
		content.name = key
		content.add_theme_constant_override("separation", 10)
		stack.add_child(content)
		pages[key] = content
	var pause: VBoxContainer = pages["pause"]
	_heading(pause, "PAUSA", "Un respiro entre fogones")
	_button(pause, "Reanudar", resume_game, "First")
	_button(pause, "Ajustes", func() -> void: _show_page("settings"), "Settings")
	_button(pause, "Salir del juego", func() -> void: _show_page("quit"), "Quit")
	var settings: VBoxContainer = pages["settings"]
	_heading(settings, "AJUSTES", "A tu gusto")
	for key: String in ["master", "music", "sfx"]:
		var row := HBoxContainer.new()
		settings.add_child(row)
		var title := Label.new()
		title.text = {"master": "Volumen general", "music": "Música", "sfx": "Efectos"}[key]
		title.custom_minimum_size.x = 170
		row.add_child(title)
		var slider := HSlider.new()
		slider.name = "First" if key == "master" else key
		slider.modulate = Color("e6b56c")
		slider.min_value = 0
		slider.max_value = 100
		slider.step = 1
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.custom_minimum_size.x = 190
		row.add_child(slider)
		var number := Label.new()
		number.custom_minimum_size.x = 54
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(number)
		sliders[key] = slider
		value_labels[key] = number
		slider.value_changed.connect(func(value: float) -> void: _change_setting(key, value / 100.0))
	for key: String in ["fullscreen", "vsync", "ambient_motion"]:
		var toggle := CheckButton.new()
		toggle.name = key
		toggle.text = {"fullscreen": "Pantalla completa", "vsync": "Sincronización vertical", "ambient_motion": "Movimiento ambiental"}[key]
		settings.add_child(toggle)
		toggles[key] = toggle
		toggle.toggled.connect(func(enabled: bool) -> void: _change_setting(key, enabled))
	notice = Label.new()
	notice.text = "Los cambios se guardan automáticamente."
	notice.add_theme_font_size_override("font_size", 14)
	settings.add_child(notice)
	var actions := HBoxContainer.new()
	actions.name = "Actions"
	settings.add_child(actions)
	_button(actions, "Restablecer", _reset_settings, "Reset")
	_button(actions, "Volver", func() -> void: _show_page("pause"), "Back")
	var quit: VBoxContainer = pages["quit"]
	_heading(quit, "SALIR DEL JUEGO", "¿Quieres cerrar el juego?")
	_button(quit, "Cancelar", func() -> void: _show_page("pause"), "First")
	_button(quit, "Salir", _quit_game, "ConfirmQuit")

func _heading(parent: Control, title: String, subtitle: String) -> void:
	var heading := Label.new()
	heading.text = title
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 28)
	parent.add_child(heading)
	var caption := Label.new()
	caption.text = subtitle
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 15)
	parent.add_child(caption)
	parent.add_child(HSeparator.new())

func _button(parent: Control, text: String, action: Callable, node_name: String) -> void:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.custom_minimum_size.y = 42
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(action)
	parent.add_child(button)

func _sync_settings() -> void:
	syncing = true
	for key: String in sliders:
		sliders[key].value = float(AppSettings.values[key]) * 100.0
		value_labels[key].text = "%d %%" % int(sliders[key].value)
	for key: String in toggles:
		toggles[key].button_pressed = bool(AppSettings.values[key])
	syncing = false

func _change_setting(key: String, value: Variant) -> void:
	if syncing:
		return
	var result: Error = AppSettings.set_preference(key, value)
	_apply_motion()
	_sync_settings()
	notice.text = "Los cambios se guardan automáticamente." if result == OK else "No se han podido guardar los ajustes."

func _reset_settings() -> void:
	var result: Error = AppSettings.reset_preferences()
	_apply_motion()
	_sync_settings()
	notice.text = "Ajustes restablecidos." if result == OK else "No se han podido guardar los ajustes."

func _apply_motion() -> void:
	var ambience: Control = get_parent().get_node("Ambience")
	ambience.motion_enabled = bool(AppSettings.values["ambient_motion"])

func _quit_game() -> void:
	get_tree().quit()
