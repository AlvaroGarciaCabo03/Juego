extends SceneTree

var failures: int = 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func run() -> void:
	root.size = Vector2i(1024, 512)
	var kitchen: Control = load("res://scenes/kitchen.tscn").instantiate()
	root.add_child(kitchen)
	await process_frame
	check(kitchen.current_station == 0, "Must start on Tabla")
	check(kitchen.panel_texture.get_width() == 1024, "Artwork must be loaded")
	# Exercise actual GUI hit-testing and pressed/released input, not signal emission.
	for index: int in [1, 2, 0, 2, 1, 0]:
		var button: Button = kitchen.navigation.get_child(index)
		var click_position: Vector2 = button.get_global_rect().get_center()
		var motion := InputEventMouseMotion.new()
		motion.position = click_position
		root.push_input(motion)
		for pressed: bool in [true, false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = pressed
			click.position = click_position
			root.push_input(click)
			await process_frame
		check(kitchen.current_station == index, "Click did not select station %d" % index)
		check(kitchen.panel_texture.region.position.y == index * 512, "Wrong image region")
		for other: int in range(3):
			check(kitchen.navigation.get_child(other).button_pressed == (other == index), "Incorrect selected tab")
	# An unrelated click must leave the current image unchanged.
	var outside := InputEventMouseButton.new()
	outside.position = Vector2(50, 50)
	outside.button_index = MOUSE_BUTTON_LEFT
	outside.pressed = true
	root.push_input(outside)
	await process_frame
	check(kitchen.current_station == 0, "Background click switched station")
	print("Navigation smoke: 6 GUI clicks, all 3 screens, background click; failures: ", failures)
	kitchen.queue_free()
	await process_frame
	quit(1 if failures else 0)
