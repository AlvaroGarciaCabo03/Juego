extends SceneTree

const Session := preload("res://scripts/game_session.gd")
const Cooking := preload("res://scripts/cooking_interaction.gd")
const FIRST_NOTE: int = Session.NOTES_PER_HALF

var failures: int = 0
var session: Session
var cooking: Cooking


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var kitchen: Control = load("res://scenes/kitchen.tscn").instantiate()
	session = kitchen.get_node("GameSession")
	cooking = kitchen.get_node("WorldPresenter/World/CookingInteraction")
	session.save_path = "user://pan_presentation_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	root.size = Vector2i(1024, 512)
	root.add_child(kitchen)
	await process_frame
	session.start_shift()
	kitchen.set_process(false)
	session.advance_to(Session.PAN_BEAT * Session.BEAT_SECONDS)
	check(cooking.pan_feedback_progress() == 1.0, "Entrar en Sartén no debe repetir el fallo de Tabla")
	await check_pointer_and_pause()
	await check_other_judgements()
	kitchen.free()
	print("Pan presentation smoke: vista previa, clic, pausa y juicios; fallos: ", failures)
	quit(1 if failures else 0)


func check_pointer_and_pause() -> void:
	var first_time: float = session.note_time(FIRST_NOTE)
	var target: Vector2 = Session.pan_target(FIRST_NOTE)
	var preview: Vector2 = Session.pan_target(FIRST_NOTE + 1)
	check(Session.PAN_TARGET_RADIUS == 27.0, "El disco activo debe medir 27 px de radio")
	check(not Session.is_pan_preview_hit(Session.TOTAL_NOTES - 1, target),
		"La última diana no debe anticipar otra")

	session.advance_to(first_time)
	send_button(preview, true)
	send_button(preview, false)
	check(session.next_note == FIRST_NOTE and cooking.pan_feedback_progress() == 1.0,
		"Pulsar la vista previa al ritmo no debe consumir la diana ni emitir un fallo")
	send_button(target + Vector2(27, 0), true)
	check(session.last_judgement == Session.Judgement.PERFECT and session.pan_points == 2,
		"El extremo del disco debe registrar un Perfecto")
	session.advance_to(first_time + 0.10)
	var held_bowl: Vector2 = cooking.spoon_bowl_position()
	var held_feedback: float = cooking.pan_feedback_progress()
	var held_radius: float = cooking.approach_radius(FIRST_NOTE + 1)
	paused = true
	session.advance_to(first_time + 0.3)
	await process_frame
	check(cooking.spoon_bowl_position() == held_bowl and cooking.pan_feedback_progress() == held_feedback
		and cooking.approach_radius(FIRST_NOTE + 1) == held_radius,
		"Pausar debe congelar el barrido, la respuesta local y el aro")
	paused = false
	session.advance_to(first_time + Cooking.FEEDBACK_SECONDS + 0.01)
	check(cooking.pan_feedback_progress() == 1.0, "La respuesta local debe durar 300 ms de juego")

	session.advance_to(session.note_time(FIRST_NOTE + 1) - 0.11)
	var motion := InputEventMouseMotion.new()
	motion.position = preview
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(motion)
	await process_frame
	check(session.next_note == FIRST_NOTE + 1, "Arrastrar el botón pulsado no debe activar la nueva diana")
	send_button(preview, false)
	check(session.next_note == FIRST_NOTE + 1, "Soltar sobre la nueva diana no debe activarla")
	send_button(preview, true)
	send_button(preview, false)
	check(session.last_judgement == Session.Judgement.GOOD and session.pan_points == 3
		and cooking.pan_feedback_progress() == 0.0, "Un clic nuevo a 110 ms debe mostrar Bien")


func check_other_judgements() -> void:
	var third: int = FIRST_NOTE + 2
	session.advance_to(session.note_time(third))
	var bowl: Vector2 = cooking.spoon_bowl_position()
	var miss_point: Vector2 = Session.pan_target(third) + Vector2(28, 0)
	check(Session.is_over_pan(miss_point), "El clic de prueba a 28 px debe quedar sobre la comida")
	send_button(miss_point, true)
	send_button(miss_point, false)
	check(session.next_note == third + 1 and session.last_judgement == Session.Judgement.MISS
		and session.pan_points == 3 and cooking.pan_feedback_progress() == 0.0,
		"Errar el disco sobre la comida debe mostrar Fallo una sola vez")
	check(cooking.spoon_bowl_position() == bowl, "Un fallo no debe activar un nuevo gesto de remover")
	var fourth: int = third + 1
	session.advance_to(session.note_time(fourth) + session.note_window(fourth) + 0.01)
	check(session.next_note == fourth + 1 and session.last_judgement == Session.Judgement.MISS
		and cooking.pan_feedback_progress() == 0.0, "Una diana vencida debe mostrar el mismo Fallo")


func send_button(point: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	root.push_input(event)


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
