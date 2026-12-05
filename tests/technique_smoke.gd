extends SceneTree

const Session := preload("res://scripts/technique_session.gd")

var failures: int = 0
var kitchen: Control
var session: Session


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1024, 512)
	var entry: String = ProjectSettings.get_setting("application/run/main_scene")
	check(entry == "res://scenes/technique_kitchen.tscn", "The technique kitchen must be the main scene")
	var scene := load(entry) as PackedScene
	kitchen = scene.instantiate() as Control if scene else null
	if kitchen == null:
		quit(1)
		return
	root.add_child(kitchen)
	current_scene = kitchen
	session = kitchen.session
	await process_frame

	check_stock(0, 2, 2)
	check(root.gui_get_focus_owner() == button("Tabla"), "Opening focus is on Tabla")
	check(button("Sarten").disabled and not button("ComprarSarten").visible, "The pan starts locked")
	check(not session.advance() and not session.buy_pan() and not session.cook(Session.Method.PAN), "Learning cannot be skipped")
	check(not label("PlateTitle").text.contains("Sofrito") and not control("Sofrito").visible, "Undiscovered recipe remains hidden")
	await key_press(KEY_ENTER)
	check_stock(2, 1, 1)
	check(kitchen.kitchen_ui.plate.get_kind() == "salad", "The first button prepares the salad")
	check(label("PhaseDetail").text.contains("1/2"), "The tutorial tracks the first salad")

	await check_showcase()
	await click("Tabla")
	check_stock(4, 0, 0)
	check(root.gui_get_focus_owner() == button("ComprarSarten"), "The purchase receives focus after two salads")
	await click("ComprarSarten")
	check_stock(0, 1, 2)
	check(session.phase == Session.Phase.TRIAL and session.has_pan and not session.knows_sofrito, "The purchase only unlocks the tool")
	check(root.gui_get_focus_owner() == button("Sarten"), "The new technique receives focus")
	check(not (button("Sarten").get_node("ToolDetail") as Label).text.contains("monedas"), "The undiscovered technique hides its reward")
	await click("Sarten")
	check_stock(3, 0, 0)
	check(session.trial_choice == Session.Method.PAN and control("Sofrito").visible, "Cooking the trial unlocks the recipe")
	check(label("PlateTitle").text == "¡Sofrito descubierto!" and kitchen.kitchen_ui.plate.get_kind() == "sofrito", "The first sofrito receives a discovery reveal")
	check(root.gui_get_focus_owner() == button("Avanzar"), "Continuing receives focus when supplies run out")
	await click("Avanzar")
	check_stock(3, 2, 2)
	await click("Tabla")
	check_stock(5, 1, 1)
	check(button("Sarten").disabled, "The pan costs two turns")
	await click("Tabla")
	check_stock(7, 0, 0)
	await click("Avanzar")
	check_stock(7, 1, 2)
	await click("Sarten")
	check_stock(10, 0, 0)
	check(label("PlateTitle").text == "Sofrito", "The discovery occurs once")
	await click("Avanzar")
	check(session.phase == Session.Phase.FINISHED, "Round two can finish the game")
	check(label("SummaryChoice0").text == "Ronda 1 · Ensalada + Ensalada", "Round one lists both plates")
	check(label("SummaryChoice1").text == "Ronda 2 · Sofrito", "Round two lists its own plate")
	check(label("SummaryChoice2").text == "Prueba opcional · Sofrito", "The trial has a separate line")
	check(label("SummaryTotal").text.begins_with("7 "), "Only round earnings count towards the summary total")

	await click("Reiniciar")
	check_stock(0, 2, 2)
	check(session.trial_choice == Session.Method.NONE and session.round_choices(0).is_empty() and session.round_choices(1).is_empty(), "Reset clears previous choices")
	check(not control("Sofrito").visible and kitchen.kitchen_ui.plate.get_kind() == "ingredients", "Reset clears recipe and plate")
	await click("Tabla")
	await click("Tabla")
	await click("ComprarSarten")
	await click("Avanzar")
	check_stock(0, 2, 2)
	await click("Tabla")
	await click("Avanzar")
	check_stock(2, 1, 2)
	await click("Avanzar")
	check_stock(2, 1, 2)
	check(label("SummaryChoice1").text.ends_with("Sin platos"), "A round can finish with unused supplies and no dishes")
	check(not label("SummaryChoice2").is_visible_in_tree() and not control("Sofrito").visible, "The trial and the discovery are optional")
	await click("OpenDemo")
	session.reset_game()
	await process_frame
	check(not kitchen.kitchen_ui.demo_open and kitchen.kitchen_ui.demo_elapsed == 0.0, "Restart closes an in-progress showcase")
	check(root.gui_get_focus_owner() == button("Tabla"), "Restart returns focus to the first technique")
	check_stock(0, 2, 2)

	print("Technique smoke: tutorial, purchase, trial, two rounds, recipe, summary, reset, keyboard and paused showcase. Failures: ", failures)
	kitchen.queue_free()
	await process_frame
	quit(1 if failures else 0)


func check_showcase() -> void:
	var initial_time_scale: float = Engine.time_scale
	Engine.time_scale = 10.0
	await click("OpenDemo")
	check(kitchen.kitchen_ui.demo_open and root.gui_get_focus_owner() == button("CloseDemo"), "The showcase opens with a focused return button")
	await key_press(KEY_TAB)
	check(root.gui_get_focus_owner() == button("PauseButton"), "Keyboard can reach pause in the showcase")
	await key_press(KEY_TAB)
	check(root.gui_get_focus_owner() == button("ReplayDemo"), "Keyboard focus stays in the showcase and pause")
	await wait_for_showcase(1.6)
	check(kitchen.kitchen_ui.demo_plate.get_kind() == "salad", "The showcase first cooks a salad")
	await key_press(KEY_ESCAPE)
	var stopped_time: float = kitchen.kitchen_ui.demo_elapsed
	for frame: int in range(4):
		await process_frame
	check(paused and kitchen.kitchen_ui.demo_elapsed == stopped_time, "The showcase freezes while paused")
	await key_press(KEY_ESCAPE)
	await wait_for_showcase(4.5)
	check(kitchen.kitchen_ui.demo_plate.get_kind() == "ingredients", "The showcase returns to the ingredients")
	await wait_for_showcase(6.3)
	check(kitchen.kitchen_ui.demo_plate.get_kind() == "sofrito", "The showcase cooks a sofrito")
	await wait_for_showcase(10.0)
	check(kitchen.kitchen_ui.demo_elapsed == 10.0 and not kitchen.kitchen_ui.is_processing(), "The showcase stops after ten seconds")
	await click("ReplayDemo")
	check(kitchen.kitchen_ui.demo_elapsed < 1.0 and kitchen.kitchen_ui.demo_plate.get_kind() == "ingredients", "Replay starts from the ingredients")
	await click("CloseDemo")
	check(not kitchen.kitchen_ui.demo_open and not kitchen.kitchen_ui.is_processing(), "Closing the showcase cancels playback")
	check_stock(2, 1, 1)
	check(not session.knows_sofrito and not control("Sofrito").visible, "The showcase leaves the recipe book untouched")
	check(kitchen.kitchen_ui.plate.get_kind() == "salad", "The original plate is preserved when returning")
	Engine.time_scale = initial_time_scale


func wait_for_showcase(seconds: float) -> void:
	var deadline: int = Time.get_ticks_msec() + 2000
	while kitchen.kitchen_ui.demo_elapsed < seconds and Time.get_ticks_msec() < deadline:
		await process_frame
	check(kitchen.kitchen_ui.demo_elapsed >= seconds, "Showcase did not reach %.2fs" % seconds)


func check_stock(coins: int, portions: int, turns: int) -> void:
	check(
		[session.coins, session.portions, session.turns] == [coins, portions, turns],
		"Expected resources %s, got %s" % [[coins, portions, turns], [session.coins, session.portions, session.turns]]
	)
	check(label("Monedas").text == str(coins) and label("Raciones").text == str(portions) and label("Turnos").text == str(turns), "The resource counters reflect the session")


func click(node_name: String) -> void:
	var target: Button = button(node_name)
	check(target.is_visible_in_tree() and not target.disabled, "%s is available" % node_name)
	var point: Vector2 = target.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion)
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = point
		root.push_input(event)
		await process_frame


func key_press(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = pressed
		root.push_input(event)
		await process_frame


func control(node_name: String) -> Control:
	return kitchen.find_child(node_name, true, false) as Control


func button(node_name: String) -> Button:
	return control(node_name) as Button


func label(node_name: String) -> Label:
	return control(node_name) as Label


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
