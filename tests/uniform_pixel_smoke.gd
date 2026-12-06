extends SceneTree

const Session := preload("res://scripts/game_session.gd")
const Cooking := preload("res://scripts/cooking_interaction.gd")
const LOGICAL_SIZE := Vector2i(1024, 512)
const RASTER_SIZE := Vector2i(512, 256)
const PIXEL_SIZE: int = 2

var failures: int = 0


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	root.size = LOGICAL_SIZE
	var kitchen: Control = load("res://scenes/kitchen.tscn").instantiate()
	var session: Session = kitchen.get_node("GameSession")
	var presenter: SubViewportContainer = kitchen.get_node("WorldPresenter")
	var world: SubViewport = presenter.get_node("World")
	var cooking: Cooking = world.get_node("CookingInteraction")
	session.save_path = "user://uniform_pixel_%d.json" % OS.get_process_id()
	root.add_child(kitchen)
	await process_frame
	check(world.get_texture().get_size() == Vector2(RASTER_SIZE) and cooking.size == Vector2(LOGICAL_SIZE),
		"La cámara debe renderizar la cocina a 512 × 256 conservando la composición de 1024 × 512")

	session.start_shift()
	kitchen.set_process(false)
	var first_time: float = session.note_time(0)
	session.advance_to(first_time)
	await capture(kitchen, "knife_rest")
	click(Vector2(650, 400))
	check(session.next_note == 0, "La madera fuera del ingrediente no debe cortar")
	click(cooking.cut_contact)
	check(session.knife_points == 2, "Un clic en el filo debe acertar sobre la zanahoria")
	session.advance_to(first_time + 0.045)
	await capture(kitchen, "knife_contact")

	root.size = LOGICAL_SIZE * 2
	await process_frame
	await process_frame
	check(root.size == LOGICAL_SIZE * 2, "La ventana de prueba debe ampliarse al doble")
	check(world.get_texture().get_size() == Vector2(RASTER_SIZE) and cooking.size == Vector2(LOGICAL_SIZE),
		"Ampliar la ventana debe conservar la resolución de la cocina")
	check(root.get_final_transform().get_scale().is_equal_approx(Vector2(2, 2)),
		"El encuadre base debe ampliarse con un factor entero de dos")

	var first_pan: int = Session.NOTES_PER_HALF
	var first_pan_time: float = session.note_time(first_pan)
	var first_pan_target: Vector2 = Session.pan_target(first_pan)
	session.advance_to(first_pan_time)
	move_pointer(first_pan_target)
	check(cooking._pointer_position.is_equal_approx(first_pan_target),
		"El cursor sobre la diana debe conservar sus coordenadas lógicas al ampliar")
	move_pointer(Vector2(80, 80))
	check(cooking._pointer_position == Vector2.INF, "El cursor fuera de la sartén debe limpiar el hover")
	move_pointer(first_pan_target)
	paused = true
	click(first_pan_target)
	check(session.next_note == first_pan, "El clic en pausa no debe alcanzar la diana")
	paused = false
	await capture(kitchen, "pan_target")
	click(first_pan_target)
	check(session.pan_points == 2, "Un clic en el centro de la diana ampliada debe acertar")
	session.advance_to(first_pan_time + 0.17)
	await capture(kitchen, "pan_sweep")

	var second_pan: int = first_pan + 1
	var miss_point: Vector2 = Session.pan_target(second_pan) + Vector2(28, 0)
	check(Session.is_over_pan(miss_point), "El clic de prueba debe quedar sobre la sartén")
	session.advance_to(session.note_time(second_pan))
	click(miss_point)
	check(session.last_judgement == Session.Judgement.MISS and session.pan_points == 2,
		"Un clic un píxel fuera del radio debe fallar también con la ventana ampliada")

	kitchen.free()
	print("Uniform pixel smoke: resolución, clic, hover y escala de ventana. Fallos: ", failures)
	quit(1 if failures else 0)


func click(logical_position: Vector2) -> void:
	move_pointer(logical_position)
	for down: bool in [true, false]:
		var button := InputEventMouseButton.new()
		button.position = root.get_final_transform() * logical_position
		button.button_index = MOUSE_BUTTON_LEFT
		button.pressed = down
		root.push_input(button)


func move_pointer(logical_position: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = root.get_final_transform() * logical_position
	root.push_input(motion)


func capture(kitchen: Control, name: String) -> void:
	if not OS.get_cmdline_user_args().has("--capture") or DisplayServer.get_name() == "headless":
		return
	var launcher: Button = kitchen.get_node("PauseMenu").launcher
	launcher.hide()
	await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var world: SubViewport = kitchen.get_node("WorldPresenter/World")
	check(matches_pixel_grid(image, world.get_texture().get_image()),
		"La captura de %s debe componer cada píxel del mundo en una celda de 2 × 2" % name)
	check(image.save_png("/tmp/juego_%s.png" % name) == OK, "No se pudo guardar la captura de " + name)
	launcher.show()


func matches_pixel_grid(image: Image, raster: Image) -> bool:
	if image.get_size() != LOGICAL_SIZE or raster.get_size() != RASTER_SIZE:
		return false
	for y: int in range(RASTER_SIZE.y):
		for x: int in range(RASTER_SIZE.x):
			var source: Color = raster.get_pixel(x, y)
			for dy: int in range(PIXEL_SIZE):
				for dx: int in range(PIXEL_SIZE):
					if image.get_pixel(x * PIXEL_SIZE + dx, y * PIXEL_SIZE + dy) != source:
						return false
	return true


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
