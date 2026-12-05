extends SceneTree

const Session := preload("res://scripts/game_session.gd")

var failures: int = 0
var save_path: String
var kitchen: Control
var session: Session
var action: Button
var shop: PanelContainer


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	root.size = Vector2i(1024, 512)
	var base: String = "user://rhythm_smoke_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	await open_kitchen(base + "_gui.json")
	await check_rhythm_inputs()
	await check_pending_and_settled()
	close_kitchen()
	clean_save(save_path)

	await open_kitchen(base + "_economy.json")
	check_scores_and_upgrades()
	await check_abandoned_shift()
	close_kitchen()
	clean_save(save_path)
	await process_frame
	print("Gameplay smoke: ritmo, dos estaciones, juicios, pausa, árbol, cobro y reapertura; fallos: ", failures)
	quit(1 if failures else 0)


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func open_kitchen(path: String) -> void:
	save_path = path
	kitchen = load("res://scenes/kitchen.tscn").instantiate()
	session = kitchen.get_node("GameSession")
	session.save_path = path
	action = kitchen.get_node("GameplayUI/Order/Content/Action")
	shop = kitchen.get_node("GameplayUI/Shop")
	root.add_child(kitchen)
	await process_frame


func close_kitchen() -> void:
	kitchen.free()


func check_rhythm_inputs() -> void:
	check(kitchen.current_station == Session.Station.BOARD and action.text == "Empezar jornada", "Tabla debe ofrecer empezar")
	check(not shop.visible and not session.buy_upgrade(Session.Station.CUSTOMER, Session.Upgrade.KNIFE, 1),
		"El árbol y las compras necesitan una jornada liquidada")
	await click(action)
	check(session.phase == Session.Phase.COUNT_IN, "Empezar debe iniciar cuatro pulsos de entrada")
	await key(KEY_ESCAPE)
	var frozen: float = session.elapsed
	await process_frame
	await process_frame
	check(paused and session.elapsed == frozen, "La pausa debe congelar el reloj de las notas")
	check(session.hit(Session.Hit.CUT) == Session.Judgement.NONE, "La pausa debe rechazar golpes")
	await key(KEY_ESCAPE)
	check(not paused, "Escape debe reanudar la jornada")

	# Use absolute timestamps for timing checks. Inputs still use the real GUI.
	kitchen.set_process(false)
	session.advance_to(Session.COUNT_BEATS * Session.BEAT_SECONDS)
	check(session.phase == Session.Phase.KNIFE, "Tabla debe empezar al cuarto pulso")
	kitchen.show_station(Session.Station.CUSTOMER)
	check(kitchen.current_station == Session.Station.BOARD, "La navegación no debe saltar un turno")

	session.advance_to(session.note_time(0))
	await key(KEY_SPACE)
	check(session.knife_points == 2 and session.last_judgement == Session.Judgement.PERFECT,
		"Espacio centrado debe dar Perfecto")
	await key(KEY_SPACE)
	check(session.knife_points == 2, "Un segundo golpe sobre la nota no debe puntuar")

	session.advance_to(session.note_time(1) - 0.120)
	root.push_input(key_event(KEY_SPACE, true, true))
	await process_frame
	check(session.next_note == 1, "El eco de mantener pulsado no debe puntuar")
	await click(kitchen.get_node("GameplayUI/WorkArea"))
	check(session.knife_points == 3 and session.last_judgement == Session.Judgement.GOOD,
		"Un clic a 120 ms debe dar Bien")
	session.advance_to(session.note_time(2) - 0.210)
	await key(KEY_SPACE)
	check(session.next_note == 2, "Un golpe temprano fuera de la ventana se ignora")
	session.advance_to(session.note_time(2) + 0.210)
	check(session.next_note == 3 and session.last_judgement == Session.Judgement.MISS,
		"Una nota caducada debe fallar")

	session.advance_to(Session.PAN_BEAT * Session.BEAT_SECONDS)
	check(kitchen.current_station == Session.Station.PAN and session.phase == Session.Phase.PAN,
		"La segunda mitad debe mostrar Sartén automáticamente")
	check(session.next_note == Session.NOTES_PER_HALF, "Deben caducar todas las notas de Tabla que ya pasaron")
	session.advance_to(session.note_time(8))
	await key(KEY_D)
	check(session.pan_points == 0 and session.last_judgement == Session.Judgement.MISS, "La dirección contraria consume la nota")
	await key(KEY_A)
	check(session.pan_points == 0, "Corregir la dirección de la misma nota no debe puntuar")
	session.advance_to(session.note_time(9))
	await click(kitchen.get_node("GameplayUI/Order/Content/PanControls/Right"))
	session.advance_to(session.note_time(10))
	await key(KEY_A)
	check(session.pan_points == 4, "Los botones y A deben reconocer direcciones alternas")

	session.advance_to(Session.END_BEAT * Session.BEAT_SECONDS)
	check(kitchen.current_station == Session.Station.CUSTOMER and session.phase == Session.Phase.SERVICE,
		"El final de la música debe llevar a Cliente")
	check(action.text == "Servir y cobrar" and not shop.visible, "Antes de servir debe verse el cobro sin árbol")
	check(not session.buy_upgrade(Session.Station.CUSTOMER, Session.Upgrade.PAN, 1),
		"No se puede comprar antes del cobro")
	check(session.money == 0 and session.result()["income"] == 9, "El resultado pendiente debe calcular el cobro sin ingresarlo")


func check_pending_and_settled() -> void:
	close_kitchen()
	await open_kitchen(save_path)
	check(session.phase == Session.Phase.SERVICE and kitchen.current_station == Session.Station.CUSTOMER,
		"La reapertura debe recuperar una jornada terminada sin liquidar")
	check(session.money == 0 and session.result()["income"] == 9 and not shop.visible,
		"El servicio pendiente debe restaurarse sin cobro ni árbol")
	await key(KEY_ENTER)
	check(session.phase == Session.Phase.RESULT and shop.visible and session.money == 9,
		"Servir con Intro debe cobrar y abrir el árbol")
	check(not session.settle_shift() and session.money == 9, "Una segunda liquidación no puede volver a cobrar")
	close_kitchen()
	await open_kitchen(save_path)
	check(session.phase == Session.Phase.RESULT and session.shifts == 1 and session.money == 9,
		"Al reabrir, el cobro ya registrado debe seguir liquidado")
	check(FileAccess.file_exists(save_path + ".bak"), "Debe existir una copia del registro anterior")


func check_scores_and_upgrades() -> void:
	check(session.start_shift(), "Debe empezar la jornada vacía")
	kitchen.set_process(false)
	session.advance_to(Session.END_BEAT * Session.BEAT_SECONDS)
	check(session.result()["dishes"] == 0 and session.result()["income"] == 0, "Sin aciertos no debe haber platos ni pago")
	check(session.settle_shift(), "Una jornada vacía se puede liquidar")

	play_pattern(0.120)
	check(session.result()["dishes"] == 2 and session.result()["income"] == 16, "Todos Bien deben producir dos platos y 16 monedas")
	check(session.settle_shift(), "Debe poder cobrarse la jornada de dos platos")

	play_pattern(0.0)
	check(session.result()["dishes"] == 4 and session.result()["income"] == 40, "Todos Perfecto deben dar cuatro platos y 40 monedas")
	check(session.settle_shift(), "Debe poder cobrarse una jornada perfecta")
	check(not session.buy_upgrade(Session.Station.CUSTOMER, Session.Upgrade.KNIFE, 2), "El nivel II debe exigir el nivel I")
	check(not session.buy_upgrade(Session.Station.BOARD, Session.Upgrade.KNIFE, 1), "Las mejoras pertenecen a Cliente")
	check(session.buy_upgrade(Session.Station.CUSTOMER, Session.Upgrade.KNIFE, 1), "Debe poder comprarse Cuchillo I")
	check(session.buy_upgrade(Session.Station.CUSTOMER, Session.Upgrade.DISHES, 1), "Debe poder comprarse Vajilla I")
	check(session.money == 26 and not session.buy_upgrade(Session.Station.CUSTOMER, Session.Upgrade.KNIFE, 2),
		"Comprar debe descontar fondos. 26 no alcanzan para Cuchillo II.")

	play_pattern(0.120)
	check(session.result()["income"] == 20, "Vajilla I debe pagar 20 monedas por dos platos sin propina")
	check(session.settle_shift(), "La compra de vajilla debe conservarse al cobrar")


func check_abandoned_shift() -> void:
	var money: int = session.money
	var shifts: int = session.shifts
	check(session.start_shift(), "Se puede iniciar otro turno tras comprar")
	kitchen.set_process(false)
	session.advance_to(session.note_time(0) + 0.170)
	check(session.hit(Session.Hit.CUT) == Session.Judgement.GOOD, "Cuchillo I debe admitir un acierto a 170 ms")
	session.advance_to(session.note_time(8) + 0.170)
	check(session.hit(Session.Hit.LEFT) == Session.Judgement.NONE, "Sartén sin mejorar no admite 170 ms")
	close_kitchen()
	await open_kitchen(save_path)
	check(session.phase == Session.Phase.RESULT and session.money == money and session.shifts == shifts,
		"Cerrar durante una jornada debe recuperar el último cierre sin ingreso adicional")
	check(session.upgrade_levels[Session.Upgrade.KNIFE] == 1 and session.upgrade_levels[Session.Upgrade.DISHES] == 1,
		"Se deben restaurar las compras en el cierre anterior")


func play_pattern(offset: float) -> void:
	check(session.start_shift(), "La jornada anterior debe permitir otra")
	kitchen.set_process(false)
	for index: int in range(Session.TOTAL_NOTES):
		session.advance_to(session.note_time(index) + offset)
		session.hit(session.note_hit(index))
	session.advance_to(Session.END_BEAT * Session.BEAT_SECONDS)


func clean_save(path: String) -> void:
	for suffix: String in ["", ".bak", ".tmp", ".bak.tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)


func key_event(code: Key, down: bool, echo: bool = false) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	event.echo = echo
	return event


func key(code: Key) -> void:
	for down: bool in [true, false]:
		root.push_input(key_event(code, down))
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
