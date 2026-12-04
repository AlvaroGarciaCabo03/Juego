extends SceneTree

const Session := preload("res://scripts/game_session.gd")

var failures: int = 0
var save_path: String
var kitchen: Control
var session: Session
var action: Button
var navigation: HBoxContainer


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	root.size = Vector2i(1024, 512)
	save_path = "user://gameplay_smoke_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	await open_kitchen()
	await first_order()
	await second_order_and_upgrade()
	await reload_in_progress()
	check_unlocks_and_goal()
	close_kitchen()
	await process_frame
	for suffix: String in ["", ".bak", ".tmp", ".bak.tmp"]:
		if FileAccess.file_exists(save_path + suffix):
			DirAccess.remove_absolute(save_path + suffix)
	print("Gameplay smoke: ratón, teclado, pedidos, pausa, propina, mejoras, guardado y meta; fallos: ", failures)
	quit(1 if failures else 0)


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func open_kitchen() -> void:
	kitchen = load("res://scenes/kitchen.tscn").instantiate()
	session = kitchen.get_node("GameSession")
	session.save_path = save_path
	action = kitchen.get_node("GameplayUI/Order/Content/Action")
	navigation = kitchen.get_node("Navigation")
	root.add_child(kitchen)
	await process_frame


func close_kitchen() -> void:
	kitchen.free()


func first_order() -> void:
	check(kitchen.current_station == Session.Station.BOARD, "La partida debe empezar en Tabla")
	check(not action.visible and session.money == 0, "Tabla debe indicar que se visite Cliente")
	await click(navigation.get_child(Session.Station.CUSTOMER))
	await click(action)
	check(session.phase == Session.Phase.PREP, "Aceptar debe empezar un pedido")
	check(not session.perform_action(Session.Station.PAN, Session.Action.CUT), "Sartén no permite cortar")

	await click(navigation.get_child(Session.Station.BOARD))
	await click(kitchen.get_node("GameplayUI/WorkArea"))
	await click(action)
	await click(navigation.get_child(Session.Station.CUSTOMER))
	check(session.cuts == 2 and not action.visible, "Cambiar de vista debe conservar dos cortes")
	await click(navigation.get_child(Session.Station.BOARD))
	await click(action)
	await click(action)
	check(session.phase == Session.Phase.CHOPPED, "Cuatro cortes deben preparar las verduras")

	await click(navigation.get_child(Session.Station.PAN))
	await click(action)
	check(session.phase == Session.Phase.COOKING, "El botón debe iniciar la cocción")
	check(not session.perform_action(Session.Station.PAN, Session.Action.TURN), "No se puede voltear antes de tiempo")
	await key(KEY_ESCAPE)
	var frozen: float = session.cook_elapsed
	await process_frame
	await process_frame
	check(paused and session.cook_elapsed == frozen, "La cocción debe detenerse al pausar")
	await key(KEY_ESCAPE)
	check(not paused, "Escape debe reanudar")
	await click(navigation.get_child(Session.Station.BOARD))
	await fast_forward(1.0)
	check(session.phase == Session.Phase.READY, "La cocción debe avanzar al visitar otra vista")

	await click(navigation.get_child(Session.Station.CUSTOMER))
	await click(action)
	check(session.money == 12 and session.served == 1, "El primer plato debe pagar 12 monedas")
	check(not session.perform_action(Session.Station.CUSTOMER, Session.Action.SERVE), "Servir dos veces no puede volver a pagar")
	var knife: Button = kitchen.get_node("GameplayUI/Shop/Content/Knife")
	check(knife.disabled and not session.buy_upgrade(Session.Station.CUSTOMER, Session.Upgrade.KNIFE), "El saldo insuficiente impide comprar")


func second_order_and_upgrade() -> void:
	await focus_action_from_station(Session.Station.CUSTOMER)
	await key(KEY_SPACE)
	check(session.phase == Session.Phase.PREP, "Espacio debe activar el botón enfocado")

	await focus_action_from_station(Session.Station.BOARD)
	for index: int in range(4):
		await key(KEY_ENTER)
	check(session.phase == Session.Phase.CHOPPED, "El teclado debe completar la preparación")

	await focus_action_from_station(Session.Station.PAN)
	await key(KEY_SPACE)
	await fast_forward(0.4)
	await focus_action_from_station(Session.Station.PAN)
	await key(KEY_SPACE)
	check(session.turned, "Dar la vuelta dentro de la ventana debe registrar propina")
	check(not session.perform_action(Session.Station.PAN, Session.Action.TURN), "El mismo plato solo se puede voltear una vez")
	await fast_forward(1.0)

	await focus_action_from_station(Session.Station.CUSTOMER)
	await key(KEY_SPACE)
	check(session.money == 27 and session.served == 2, "Una vuelta acertada debe sumar tres monedas")
	var knife: Button = kitchen.get_node("GameplayUI/Shop/Content/Knife")
	check(not knife.disabled, "El primer cuchillo debe estar disponible")
	await click(knife)
	check(session.money == 3 and session.upgrade_levels[Session.Upgrade.KNIFE] == 1, "Comprar debe descontar 24 monedas y mejorar el cuchillo")
	await click(action)
	await click(navigation.get_child(Session.Station.BOARD))
	await click(action)
	check(session.cuts == 2, "El cuchillo mejorado debe cortar dos unidades")


func reload_in_progress() -> void:
	close_kitchen()
	await open_kitchen()
	check(session.phase == Session.Phase.PREP and session.cuts == 2, "La reapertura debe conservar la preparación")
	check(session.money == 3 and session.served == 2, "La reapertura debe conservar el saldo tras la compra")
	check(session.upgrade_levels[Session.Upgrade.KNIFE] == 1, "La reapertura debe conservar las mejoras")
	await click(action)
	await click(navigation.get_child(Session.Station.PAN))
	await click(action)
	await fast_forward(0.4)
	await click(action)
	var elapsed: float = session.cook_elapsed
	close_kitchen()
	await open_kitchen()
	check(session.phase == Session.Phase.COOKING and session.turned, "La reapertura debe conservar la cocción y la vuelta")
	check(absf(session.cook_elapsed - elapsed) < 0.2, "La cocción debe reanudarse donde se guardó")
	await fast_forward(1.0)
	await click(navigation.get_child(Session.Station.CUSTOMER))
	await click(action)
	check(session.money == 18 and session.served == 3, "Completar el pedido reabierto debe cobrar una vez")
	close_kitchen()
	await open_kitchen()
	check(session.money == 18 and session.served == 3 and session.phase == Session.Phase.OFFER, "Reabrir tras cobrar debe cargar la siguiente oferta")
	close_kitchen()
	var backup_path: String = save_path + ".bak"
	check(FileAccess.file_exists(backup_path), "El guardado debe conservar la copia anterior")
	DirAccess.remove_absolute(save_path)
	await open_kitchen()
	check(session.phase == Session.Phase.READY and session.served == 2, "Debe recuperarse la copia válida si falta el archivo principal")
	check(session.perform_action(Session.Station.CUSTOMER, Session.Action.SERVE), "La copia recuperada debe seguir siendo jugable")
	check(session.money == 18 and session.served == 3, "Recuperar copia debe restaurar un pedido y un cobro coherentes")


func check_unlocks_and_goal() -> void:
	# Continue through the normal model actions with an accelerated simulation.
	for target: int in range(4, Session.JOURNEY_GOAL + 1):
		var payout: int = session.payment()
		if target == 6:
			check(session.buy_upgrade(Session.Station.CUSTOMER, Session.Upgrade.PAN), "Debe poder comprarse la sartén")
		elif target == 9:
			check(session.buy_upgrade(Session.Station.CUSTOMER, Session.Upgrade.DISHES), "Debe poder comprarse la vajilla")
			check(session.payment() == payout + 4, "La vajilla debe sumar cuatro monedas por plato")

		check(session.perform_action(Session.Station.CUSTOMER, Session.Action.ACCEPT), "Debe aparecer otro pedido")
		while session.phase == Session.Phase.PREP:
			if not session.perform_action(Session.Station.BOARD, Session.Action.CUT):
				break
		check(session.perform_action(Session.Station.PAN, Session.Action.COOK), "Debe poder cocinarse cada receta")
		if target == 6:
			check(is_equal_approx(session.cook_seconds(), 6.8), "La sartén mejorada debe reducir la cocción de las verduras a 6,8 segundos")
			check(not session.buy_upgrade(Session.Station.CUSTOMER, Session.Upgrade.DISHES), "Solo se puede comprar entre pedidos")
		session._process(session.cook_seconds())
		check(session.perform_action(Session.Station.CUSTOMER, Session.Action.SERVE), "Debe poder servirse cada receta")
		if target == Session.MUSHROOM_UNLOCK:
			check(session.recipe()["name"] == "Setas al ajillo", "El cuarto servicio debe desbloquear setas")
		elif target == Session.RICE_UNLOCK:
			check(session.recipe()["name"] == "Arroz de la huerta", "El duodécimo servicio debe desbloquear arroz")
	check(session.served == Session.JOURNEY_GOAL, "Deben poder completarse 24 platos")
	var journey: Label = kitchen.get_node("GameplayUI/Order/Content/Journey")
	check(journey.text.contains("Meta cumplida"), "La interfaz debe anunciar el hito de 24 platos")
	check(session.perform_action(Session.Station.CUSTOMER, Session.Action.ACCEPT), "La meta debe permitir seguir jugando")


func focus_action_from_station(station: int) -> void:
	var nav: Button = navigation.get_child(station)
	nav.grab_focus()
	await key(KEY_ENTER)
	check(kitchen.current_station == station, "Intro debe elegir la estación enfocada")
	for attempt: int in range(6):
		if action.has_focus():
			break
		await key(KEY_TAB)
	check(action.has_focus(), "Tab debe llegar a la acción de la estación")


func fast_forward(fraction: float) -> void:
	Engine.time_scale = 16.0
	var deadline: int = Time.get_ticks_msec() + 3000
	while session.phase == Session.Phase.COOKING and session.cook_fraction() < fraction and Time.get_ticks_msec() < deadline:
		await process_frame
	Engine.time_scale = 1.0
	check(session.phase == Session.Phase.READY or session.cook_fraction() >= fraction, "La cocción debe avanzar")


func key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		root.push_input(event)
		await process_frame


func click(button: Control) -> void:
	check(button.is_visible_in_tree(), "El control %s debe estar visible" % button.name)
	var point: Vector2 = button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event)
		await process_frame
