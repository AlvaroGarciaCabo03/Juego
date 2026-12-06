extends SceneTree

const Session := preload("res://scripts/game_session.gd")
const Cooking := preload("res://scripts/cooking_interaction.gd")

var failures: int = 0
var kitchen: Control
var session: Session
var cooking: Cooking


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	root.size = Vector2i(1024, 512)
	var scene: PackedScene = load("res://scenes/kitchen.tscn")
	kitchen = scene.instantiate()
	session = kitchen.get_node("GameSession")
	cooking = kitchen.get_node("WorldPresenter/World/CookingInteraction")
	var path: String = "user://integrated_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	session.save_path = path
	root.add_child(kitchen)
	await process_frame
	check(cooking.knife_texture != null and cooking.spoon_texture != null, "Los utensilios deben usar las ilustraciones de la escena")
	check(cooking.carrot_texture != null and cooking.carrot_slice_texture != null
		and cooking.carrot_region.has_area() and cooking.carrot_slice_region.has_area(),
		"La zanahoria y las rodajas deben usar las ilustraciones de la escena")
	check(session.start_shift(), "La jornada debe ofrecer el turno de Tabla")
	kitchen.set_process(false)
	await check_knife_gesture()
	await check_pan_targets()
	kitchen.free()
	for suffix: String in ["", ".bak", ".tmp", ".bak.tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)
	print("Integrated smoke: corte, aro, clic, remover y pausa; fallos: ", failures)
	quit(1 if failures else 0)


func check_knife_gesture() -> void:
	var early: float = session.note_time(0) - 0.26
	session.advance_to(early)
	var raised: Vector2 = cooking.knife_blade_position()
	check(raised.y < cooking.cut_contact.y, "El cuchillo debe esperar levantado")
	await click(Vector2(50, 170))
	session.advance_to(early + 0.01)
	check(cooking.knife_blade_position() == raised, "Un clic fuera de la tabla no debe mover el cuchillo")
	await click(cooking.cut_contact)
	session.advance_to(early + 0.065)
	check(cooking.knife_blade_position().is_equal_approx(cooking.cut_contact),
		"Un clic en la tabla debe bajar el filo al punto de corte")
	check(session.next_note == 0 and session.knife_points == 0,
		"Un golpe antes de la ventana debe ser solo un gesto")

	var held: Vector2 = cooking.knife_blade_position()
	paused = true
	session.advance_to(session.note_time(0))
	await click(cooking.cut_contact)
	check(cooking.knife_blade_position().is_equal_approx(held) and session.next_note == 0,
		"Al pausar se debe congelar el gesto y bloquear nuevos golpes")
	paused = false
	session.advance_to(session.note_time(0))
	await click(cooking.cut_contact)
	check(session.next_note == 1 and session.knife_points == 2, "Un clic al pulso debe registrar un único corte perfecto")


func check_pan_targets() -> void:
	var first: int = Session.NOTES_PER_HALF
	session.advance_to(Session.PAN_BEAT * Session.BEAT_SECONDS)
	var start_radius: float = cooking.approach_radius(first)
	check(start_radius > Session.PAN_TARGET_RADIUS, "El primer aro debe anticiparse al entrar en Sartén")
	await click(Session.pan_target(first))
	check(session.next_note == first and cooking.spoon_bowl_position() == cooking.spoon_rest,
		"Un clic temprano no debe agotar el círculo ni iniciar el movimiento")
	session.advance_to(session.note_time(first) - 0.1)
	check(cooking.approach_radius(first) < start_radius, "El aro debe encogerse a medida que se acerca el pulso")
	session.advance_to(session.note_time(first))
	check(is_equal_approx(cooking.approach_radius(first), Session.PAN_TARGET_RADIUS),
		"El aro debe alcanzar el círculo en el instante exacto de la nota")
	await click(Vector2(740, 410))
	check(session.next_note == first, "Pulsar fuera de la comida no debe agotar el círculo")

	var used: Array[Vector2] = []
	for index: int in range(first, Session.TOTAL_NOTES):
		var target: Vector2 = Session.pan_target(index)
		check(target not in used and Session.is_over_pan(target), "Cada círculo debe ocupar un centro distinto sobre la comida")
		used.append(target)
		var at: float = session.note_time(index)
		session.advance_to(at)
		var before: Vector2 = cooking.spoon_bowl_position()
		if index + 1 < Session.TOTAL_NOTES:
			await click(Session.pan_target(index + 1))
			check(session.next_note == index, "El destino tenue debe ignorar el clic incluso al pulso")
		await click(target + Vector2(Session.PAN_TARGET_RADIUS, 0))
		check(session.next_note == index + 1 and session.last_judgement == Session.Judgement.PERFECT,
			"El borde visible debe pertenecer al mismo círculo que recibe el clic")
		check(cooking.spoon_bowl_position().is_equal_approx(before),
			"El movimiento debe comenzar en la posición actual de la cuchara")
		session.advance_to(at + Cooking.STIR_REACH_SECONDS)
		check(cooking.spoon_bowl_position().distance_to(target) < 0.01,
			"La cuchara debe alcanzar el punto en que se pulsa")
		session.advance_to(at + Cooking.STIR_SWEEP_SECONDS)
		check(cooking.spoon_bowl_position().distance_to(target) > 5.0,
			"La cuchara debe barrer un arco después de tocar la comida")
		session.advance_to(at + Cooking.STIR_SETTLE_SECONDS)
		check(cooking.spoon_bowl_position().distance_to(cooking.spoon_rest) > 5.0,
			"La cuchara debe seguir en la sartén al acabar el arco")

	check(session.pan_points == Session.MAX_POINTS, "Ocho aciertos deben dar los dieciséis puntos disponibles")
	session.advance_to(Session.END_BEAT * Session.BEAT_SECONDS)
	check(session.phase == Session.Phase.SERVICE and kitchen.current_station == Session.Station.CUSTOMER,
		"La última nota no altera el paso automático al servicio")


func click(point: Vector2) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event)
		await process_frame


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
