extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var kitchen: Control = load("res://scenes/kitchen.tscn").instantiate()
	root.add_child(kitchen)
	await process_frame
	var menu: CanvasLayer = kitchen.get_node("PauseMenu")
	menu.open_pause()
	menu.pages["pause"].get_node("Quit").pressed.emit()
	await process_frame
	if menu.page != "quit":
		push_error("Quit confirmation did not open")
		quit(1)
		return
	print("Quit smoke: confirming exit through the wired button; process must exit with 0")
	menu.pages["quit"].get_node("ConfirmQuit").pressed.emit()
	await create_timer(1.0, true).timeout
	push_error("Quit button failed to terminate the process")
	quit(1)
