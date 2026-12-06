extends SceneTree

const Session := preload("res://scripts/game_session.gd")
const GAME_THEME := preload("res://assets/themes/game_theme.tres")

var failures: int = 0


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	root.size = Vector2i(1024, 512)
	var kitchen: Control = load("res://scenes/kitchen.tscn").instantiate()
	var session: Session = kitchen.get_node("GameSession")
	var session_save_path: String = "user://typography_smoke_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	session.save_path = session_save_path
	root.add_child(kitchen)
	await process_frame

	var font: Font = GAME_THEME.default_font
	check(font.resource_path == "res://assets/fonts/PixelifySans.ttf", "La tipografía base debe ser Pixelify Sans")
	check_font_coverage(font, "áéíóúüñÁÉÍÓÚÜÑ¿¡", "Alfabeto español")
	check(kitchen.get_theme_font("font", "TooltipLabel") == font, "Las ayudas emergentes deben usar Pixelify Sans")
	check_interface(kitchen, font)

	var menu: CanvasLayer = kitchen.get_node("PauseMenu")
	menu.open_pause()
	menu.pages["pause"].get_node("Settings").pressed.emit()
	check(menu.page == "settings", "Los ajustes deben abrirse desde la pausa")
	check_interface(menu, font)
	menu.resume_game()

	var title: Label = kitchen.get_node("GameplayUI/StationTitle")
	check(title.text == "Preparar", "La placa debe rotular la tabla")
	check(session.start_shift(), "La jornada debe comenzar")
	kitchen.set_process(false)
	session.advance_to(Session.COUNT_BEATS * Session.BEAT_SECONDS)
	check_interface(kitchen.get_node("GameplayUI"), font)
	session.advance_to(Session.PAN_BEAT * Session.BEAT_SECONDS)
	check(title.text == "Cocinar", "La placa debe rotular la sartén")
	check_interface(kitchen.get_node("GameplayUI"), font)
	session.advance_to(Session.END_BEAT * Session.BEAT_SECONDS)
	check(title.text == "Servir", "La placa debe rotular el servicio")
	check_interface(kitchen.get_node("GameplayUI"), font)
	check(session.settle_shift(), "El servicio debe abrir las mejoras")
	check_interface(kitchen.get_node("UpgradeScreen"), font)

	kitchen.queue_free()
	await process_frame
	for suffix: String in ["", ".bak", ".tmp"]:
		var path: String = session_save_path + suffix
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	print("Tipografía, rótulos y glifos españoles. Fallos: ", failures)
	quit(1 if failures else 0)


func check_interface(node: Node, font: Font) -> void:
	if node is Label or node is Button:
		var actual: Font = node.get_theme_font("font")
		if node is Label and node.label_settings and node.label_settings.font:
			actual = node.label_settings.font
		var context: String = str(node.get_path())
		check(actual == font, "%s debe compartir el recurso de fuente" % context)
		check_font_coverage(font, node.text, context)
		check_font_coverage(font, node.tooltip_text, context)
	for child: Node in node.get_children():
		check_interface(child, font)


func check_font_coverage(font: Font, value: String, context: String) -> void:
	for index: int in range(value.length()):
		var codepoint: int = value.unicode_at(index)
		if codepoint > 32:
			check(font.has_char(codepoint), "%s sin glifo para «%s»" % [context, value[index]])


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
