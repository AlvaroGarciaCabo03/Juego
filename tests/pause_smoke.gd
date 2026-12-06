extends SceneTree

const Session := preload("res://scripts/game_session.gd")
var failures: int = 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func escape() -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.pressed = true
	root.push_input(key)
	await process_frame

func click(button: Control) -> void:
	var point: Vector2 = button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = point
		root.push_input(event)
		await process_frame

func run() -> void:
	root.get_node("AppSettings").reset_preferences()
	root.size = Vector2i(1024, 512)
	var kitchen: Control = load("res://scenes/kitchen.tscn").instantiate()
	var session: Session = kitchen.get_node("GameSession")
	session.save_path = "user://pause_smoke_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	root.add_child(kitchen)
	await process_frame
	var menu: CanvasLayer = kitchen.get_node("PauseMenu")
	var ambience: Control = kitchen.get_node("WorldPresenter/World/Ambience")
	var preferences: Node = root.get_node("AppSettings")
	check(session.start_shift(), "Debe poder empezar la jornada")
	kitchen.set_process(false)
	session.advance_to(Session.PAN_BEAT * Session.BEAT_SECONDS)
	await escape()
	check(paused and menu.overlay.visible, "Escape did not pause")
	var stopped: float = ambience.elapsed
	await process_frame
	await process_frame
	check(ambience.elapsed == stopped, "Ambient motion continued while paused")
	var held_note: int = session.next_note
	session.advance_to(Session.END_BEAT * Session.BEAT_SECONDS)
	check(session.next_note == held_note and kitchen.current_station == Session.Station.PAN,
		"La pausa debe detener la jornada en Sartén")
	await click(menu.pages["pause"].get_node("Settings"))
	check(menu.page == "settings" and paused, "Settings page failed")
	for index: int in range(10):
		var tab := InputEventKey.new()
		tab.keycode = KEY_TAB
		tab.pressed = true
		root.push_input(tab)
		await process_frame
		var focused: Control = root.gui_get_focus_owner()
		check(focused != null and menu.pages["settings"].is_ancestor_of(focused), "Tab escaped the settings page")
	menu.sliders["master"].value = 0
	check(AudioServer.is_bus_mute(0), "Zero volume did not mute master")
	menu.sliders["music"].value = 36
	menu.toggles["ambient_motion"].button_pressed = false
	check(not ambience.motion_enabled, "Motion preference did not apply")
	var config := ConfigFile.new()
	check(config.load("user://settings.cfg") == OK, "Settings were not saved")
	check(is_equal_approx(float(config.get_value("preferences", "music", -1)), 0.36), "Music volume not persisted")
	preferences.values["music"] = 1.0
	preferences.load_preferences()
	check(is_equal_approx(preferences.values["music"], 0.36), "Saved settings did not reload")
	await escape()
	check(menu.page == "pause" and paused, "Escape from settings must return to pause")
	await click(menu.pages["pause"].get_node("Quit"))
	check(menu.page == "quit" and paused, "Quit confirmation missing")
	await escape()
	check(menu.page == "pause", "Escape failed to cancel quit")
	await click(menu.pages["pause"].get_node("First"))
	check(not paused and not menu.overlay.visible, "Resume button failed")
	check(kitchen.current_station == Session.Station.PAN, "Resume changed station")
	await click(menu.launcher)
	check(paused, "Pause button failed")
	await click(menu.pages["pause"].get_node("Settings"))
	await click(menu.pages["settings"].get_node("Actions/Reset"))
	check(ambience.motion_enabled and not AudioServer.is_bus_mute(0), "Reset did not restore defaults")
	await escape()
	await escape()
	check(not paused, "Second Escape did not resume")
	print("Pause smoke: pause, frozen gameplay, settings, persistence, back, quit cancellation, resume, defaults; failures: ", failures)
	kitchen.queue_free()
	await process_frame
	quit(1 if failures else 0)
