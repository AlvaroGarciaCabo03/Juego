extends SceneTree

const Session := preload("res://scripts/game_session.gd")
const StationTransition := preload("res://scripts/station_transition.gd")

var failures: int = 0


func _initialize() -> void:
	run.call_deferred()


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func run() -> void:
	root.size = Vector2i(1024, 512)
	var kitchen: Control = load("res://scenes/kitchen.tscn").instantiate()
	var session: Session = kitchen.get_node("GameSession")
	var transition: StationTransition = kitchen.get_node("StationTransition")
	session.save_path = "user://stations_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	root.add_child(kitchen)
	await process_frame
	check(kitchen.current_station == Session.Station.BOARD and not transition.visible,
		"La primera vista debe abrir en Tabla sin fundido")
	check(kitchen.panel_texture.get_width() == 1024, "Debe cargarse la ilustración")
	check(not kitchen.has_node("Navigation") and not kitchen.has_node("NavigationArt"),
		"La cocina no debe tener botones ni capa de navegación")

	# Exercise the old tab positions through the viewport.
	for point: Vector2 in [Vector2(301, 483), Vector2(510, 483), Vector2(719, 483)]:
		for down: bool in [true, false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = down
			click.position = point
			root.push_input(click)
			await process_frame
	check(kitchen.current_station == Session.Station.BOARD, "La banda inferior no debe cambiar la vista")

	check(session.start_shift(), "Debe poder empezar la jornada")
	kitchen.set_process(false)
	session.advance_to(Session.PAN_BEAT * Session.BEAT_SECONDS)
	check(kitchen.current_station == Session.Station.PAN and kitchen.panel_texture.region.position.y == 512,
		"Sartén debe estar visible desde el primer instante de su fase")
	check(transition.visible and transition.color.a >= StationTransition.REDUCED_ALPHA,
		"Sartén debe comenzar detrás de un velo oscuro")
	check(transition.mouse_filter == Control.MOUSE_FILTER_IGNORE, "El fundido no debe interceptar clics")
	check(transition.get_index() > kitchen.cooking.get_index(),
		"El velo debe cubrir los utensilios y las señales locales")
	var pan_start: float = Session.PAN_BEAT * Session.BEAT_SECONDS
	session.advance_to(pan_start + 0.17)
	var held: float = transition.color.a
	check(held > 0.0 and held < StationTransition.REDUCED_ALPHA,
		"El reloj musical debe revelar la sartén gradualmente")
	kitchen.show_station(Session.Station.PAN)
	check(is_equal_approx(transition.color.a, held), "Mostrar la misma vista no debe reiniciar el fundido")
	paused = true
	session.advance_to(pan_start + StationTransition.DURATION)
	await create_timer(StationTransition.DURATION + 0.05).timeout
	check(is_equal_approx(transition.color.a, held), "El fundido debe congelarse durante la pausa")
	paused = false

	var first_pan: int = Session.NOTES_PER_HALF
	session.upgrade_levels[Session.Upgrade.PAN] = Session.UPGRADE_LEVELS
	session.advance_to(session.note_time(first_pan) - session.note_window(first_pan))
	check(not transition.visible and is_zero_approx(transition.color.a),
		"La sartén debe verse despejada desde la primera ventana de acierto con máximas mejoras")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Session.pan_target(first_pan)
	root.push_input(click)
	click = click.duplicate()
	click.pressed = false
	root.push_input(click)
	check(session.pan_points == 1, "La primera diana debe aceptar un clic al inicio de su ventana")

	session.advance_to(Session.END_BEAT * Session.BEAT_SECONDS)
	check(kitchen.current_station == Session.Station.CUSTOMER and kitchen.panel_texture.region.position.y == 1024,
		"El final de la música debe mostrar Cliente")
	check(transition.visible, "La entrada a Cliente debe tener un fundido propio")
	await create_timer(StationTransition.DURATION + 0.05).timeout
	check(not transition.visible and is_zero_approx(transition.color.a), "El fundido debe limpiar su capa al terminar")
	check(session.settle_shift() and session.start_shift(), "Debe poder empezar otro turno después del cobro")
	check(kitchen.current_station == Session.Station.BOARD and transition.visible,
		"La jornada siguiente debe volver a Tabla con fundido")
	session.advance_to(StationTransition.DURATION)
	check(not transition.visible, "El velo de la vuelta a Tabla debe seguir el reloj de la nueva jornada")

	var path: String = session.save_path
	kitchen.free()
	for suffix: String in ["", ".bak", ".tmp", ".bak.tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)
	print("Station smoke: estaciones automáticas, fundido, pausa y primer clic en Sartén; fallos: ", failures)
	quit(1 if failures else 0)
