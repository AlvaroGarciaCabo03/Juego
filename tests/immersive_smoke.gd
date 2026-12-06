extends SceneTree

const Session := preload("res://scripts/game_session.gd")
const Cooking := preload("res://scripts/cooking_interaction.gd")

var failures: int = 0


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	root.size = Vector2i(1024, 512)
	var kitchen: Control = load("res://scenes/kitchen.tscn").instantiate()
	var session: Session = kitchen.get_node("GameSession")
	var cooking: Cooking = kitchen.get_node("WorldPresenter/World/CookingInteraction")
	var path: String = "user://immersive_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	session.save_path = path
	root.add_child(kitchen)
	await process_frame
	var order: PanelContainer = kitchen.get_node("GameplayUI/Order")
	var money: Label = kitchen.get_node("GameplayUI/Money")
	var title: Label = kitchen.get_node("GameplayUI/StationTitle")
	check(order.is_visible_in_tree() and money.is_visible_in_tree() and title.is_visible_in_tree(),
		"Las instrucciones y el saldo deben aparecer antes de empezar")
	check(session.start_shift(), "Se debe poder empezar desde la cocina")
	kitchen.set_process(false)
	check(not order.is_visible_in_tree() and not money.is_visible_in_tree() and not title.is_visible_in_tree(),
		"La cuenta de entrada debe mostrarse sin paneles ni saldo")
	for beat: int in range(Session.COUNT_BEATS):
		session.advance_to(beat * Session.BEAT_SECONDS)
		check(cooking.count_in_number() == Session.COUNT_BEATS - beat,
			"La cuenta sobre la zanahoria debe seguir los cuatro pulsos")

	var first: float = session.note_time(0)
	session.advance_to(Session.COUNT_BEATS * Session.BEAT_SECONDS)
	check(cooking.count_in_number() == 0 and not order.is_visible_in_tree(),
		"Cuchillo debe ocultar la cuenta y mantener fuera el panel de instrucciones")
	var initial_offset: float = cooking.knife_guide_offset(0)
	session.advance_to(first - 0.25)
	var nearest_offset: float = cooking.knife_guide_offset(0)
	check(nearest_offset > 0.0 and nearest_offset < initial_offset,
		"Las marcas se deben acercar al filo durante el anticipo")
	paused = true
	session.advance_to(first)
	await process_frame
	check(cooking.knife_guide_offset(0) == nearest_offset, "La pausa debe congelar las marcas")
	paused = false

	session.advance_to(first)
	check(is_zero_approx(cooking.knife_guide_offset(0)), "Las marcas deben coincidir en el filo al pulso")
	var outside := Vector2(640, 380)
	check(not cooking.carrot_rect(0).grow(Cooking.CARROT_HIT_MARGIN).has_point(outside),
		"El clic de prueba debe quedar sobre madera, fuera del ingrediente")
	click(outside)
	check(session.next_note == 0 and cooking.knife_blade_position().y < cooking.cut_contact.y,
		"El resto de la tabla no debe puntuar ni mover el cuchillo")
	click(cooking.cut_contact)
	click(cooking.cut_contact)
	check(session.next_note == 1 and session.knife_points == 2 and cooking.knife_feedback_progress() == 0.0,
		"Un clic en el corte debe registrar un único Perfecto local")
	session.advance_to(first + Cooking.FEEDBACK_SECONDS + 0.01)
	check(cooking.knife_feedback_progress() == 1.0, "El juicio local debe durar 300 ms de juego")

	var second: float = session.note_time(1)
	session.advance_to(second - 0.11)
	press_space()
	check(session.next_note == 2 and session.knife_points == 3 and session.last_judgement == Session.Judgement.GOOD,
		"Espacio debe conservar la misma ventana para Bien")
	var original_end: Vector2 = cooking.carrot_rect(0).get_center()
	original_end.x = cooking.carrot_rect(0).position.x + 2.0
	session.advance_to(session.note_time(2))
	click(original_end)
	check(session.next_note == 2, "La zona de clic debe acortarse junto con la zanahoria")
	session.advance_to(session.note_time(2) + session.note_window(2) + 0.01)
	check(session.next_note == 3 and session.last_judgement == Session.Judgement.MISS
		and cooking.knife_feedback_progress() == 0.0 and cooking._slices == 2,
		"Una nota fallada debe dar respuesta local sin cortar otra rodaja")

	session.advance_to(Session.PAN_BEAT * Session.BEAT_SECONDS)
	check(not order.is_visible_in_tree() and not money.is_visible_in_tree() and not title.is_visible_in_tree(),
		"Sartén debe mantener libre la cocina de paneles")
	session.advance_to(Session.END_BEAT * Session.BEAT_SECONDS)
	check(order.is_visible_in_tree() and money.is_visible_in_tree() and title.is_visible_in_tree()
		and kitchen.gameplay_ui.action_button.text == "Servir y cobrar",
		"El panel debe volver con el resultado y el cobro")
	check(session.settle_shift() and session.start_shift(), "El cobro debe dar paso a otra jornada")
	check(not order.is_visible_in_tree() and cooking._slices == 0 and cooking.count_in_number() == 4,
		"La nueva jornada debe recuperar el ingrediente entero y la cuenta local")

	kitchen.free()
	for suffix: String in ["", ".bak", ".tmp", ".bak.tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)
	print("Immersive smoke: ingrediente, marcas, cuenta, juicios y paneles; fallos: ", failures)
	quit(1 if failures else 0)


func click(point: Vector2) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.pressed = down
		root.push_input(event)


func press_space() -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_SPACE
		event.keycode = KEY_SPACE
		event.pressed = down
		root.push_input(event)


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
