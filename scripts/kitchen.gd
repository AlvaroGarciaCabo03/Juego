extends Control
## Connects the three first-person views, rhythm input and audible clock.

const Session := preload("res://scripts/game_session.gd")
const GameplayUI := preload("res://scripts/gameplay_ui.gd")
const UpgradeScreen := preload("res://scripts/upgrade_screen.gd")
const ART: Texture2D = preload("res://assets/kitchen_concept.png")
const STATIONS: Array[String] = ["Tabla", "Sartén", "Cliente"]

var current_station: int = 0
var panel_texture := AtlasTexture.new()

var _previous_phase: Session.Phase = Session.Phase.IDLE
var _fallback_elapsed: float = 0.0
var _music_running: bool = false

@onready var artwork: TextureRect = $Artwork
@onready var ambience: Control = $Ambience
@onready var navigation: HBoxContainer = $Navigation
@onready var game_session: Session = $GameSession
@onready var gameplay_ui: GameplayUI = $GameplayUI
@onready var upgrade_screen: UpgradeScreen = $UpgradeScreen


func _ready() -> void:
	panel_texture.atlas = ART
	artwork.texture = panel_texture
	gameplay_ui.bind_session(game_session)
	gameplay_ui.start_requested.connect(game_session.start_shift)
	gameplay_ui.settle_requested.connect(_settle_shift)
	gameplay_ui.strike_requested.connect(_strike)
	upgrade_screen.bind_session(game_session)
	upgrade_screen.start_requested.connect(game_session.start_shift)
	upgrade_screen.upgrade_requested.connect(_buy_upgrade)
	game_session.changed.connect(_on_session_changed)
	for index: int in range(navigation.get_child_count()):
		var button := navigation.get_child(index) as Button
		button.pressed.connect(show_station.bind(index))
		button.tooltip_text = STATIONS[index]
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	set_process(false)
	_on_session_changed()
	if game_session.phase == Session.Phase.IDLE:
		show_station(Session.Station.BOARD)
		gameplay_ui.focus_primary()


func _process(delta: float) -> void:
	_fallback_elapsed += delta
	_sync_clock()


func _input(event: InputEvent) -> void:
	if not game_session.is_playing() or not event is InputEventKey:
		return
	if event.is_echo():
		if event.is_action("ui_accept") or event.is_action("rhythm_left") or event.is_action("rhythm_right"):
			get_viewport().set_input_as_handled()
		return
	if game_session.phase in [Session.Phase.COUNT_IN, Session.Phase.KNIFE] and event.is_action("rhythm_chop"):
		if event.is_pressed():
			_strike(Session.Hit.CUT)
		get_viewport().set_input_as_handled()
	elif game_session.phase == Session.Phase.PAN:
		if event.is_action("rhythm_left"):
			if event.is_pressed():
				_strike(Session.Hit.LEFT)
			get_viewport().set_input_as_handled()
		elif event.is_action("rhythm_right"):
			if event.is_pressed():
				_strike(Session.Hit.RIGHT)
			get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	if _music_running:
		GameAudio.stop_rhythm()


func show_station(index: int) -> void:
	if game_session.phase == Session.Phase.RESULT or index < 0 or index >= STATIONS.size():
		return
	var fixed: int = _fixed_station()
	if fixed >= 0 and index != fixed:
		return

	current_station = index
	ambience.select_station(index)
	var panel_height: float = ART.get_height() / 3.0
	panel_texture.region = Rect2(0, index * panel_height, ART.get_width(), panel_height)
	for child_index: int in range(navigation.get_child_count()):
		var button := navigation.get_child(child_index) as Button
		button.set_pressed_no_signal(child_index == index)
	gameplay_ui.show_station(index)


func _on_session_changed() -> void:
	var phase: Session.Phase = game_session.phase
	if phase == _previous_phase:
		return
	_previous_phase = phase

	if phase == Session.Phase.COUNT_IN:
		_fallback_elapsed = 0.0
		GameAudio.start_rhythm(Session.BPM)
		_music_running = true
		set_process(true)
	elif phase == Session.Phase.SERVICE and _music_running:
		GameAudio.stop_rhythm()
		_music_running = false
		set_process(false)

	var showing_upgrades: bool = phase == Session.Phase.RESULT
	artwork.visible = not showing_upgrades
	ambience.visible = not showing_upgrades
	ambience.set_process(not showing_upgrades)
	navigation.visible = not showing_upgrades
	gameplay_ui.visible = not showing_upgrades
	upgrade_screen.visible = showing_upgrades
	if showing_upgrades:
		upgrade_screen.focus_primary()
		return

	var fixed: int = _fixed_station()
	for child: Node in navigation.get_children():
		var tab := child as Button
		tab.disabled = fixed >= 0
	if fixed >= 0:
		show_station(fixed)
	gameplay_ui.focus_primary()


func _fixed_station() -> int:
	match game_session.phase:
		Session.Phase.COUNT_IN, Session.Phase.KNIFE:
			return Session.Station.BOARD
		Session.Phase.PAN:
			return Session.Station.PAN
		Session.Phase.SERVICE:
			return Session.Station.CUSTOMER
	return -1


func _sync_clock() -> void:
	var audible_time: float = GameAudio.rhythm_time()
	game_session.advance_to(audible_time if audible_time >= 0.0 else _fallback_elapsed)


func _strike(input: Session.Hit) -> void:
	if not game_session.is_playing():
		return
	_sync_clock()
	var judgement: Session.Judgement = game_session.hit(input)
	match judgement:
		Session.Judgement.PERFECT, Session.Judgement.GOOD:
			GameAudio.play("chop" if input == Session.Hit.CUT else "turn")
		Session.Judgement.MISS:
			GameAudio.play("error")


func _settle_shift() -> void:
	if current_station == Session.Station.CUSTOMER and game_session.settle_shift():
		GameAudio.play("serve")


func _buy_upgrade(upgrade: int, level: int) -> void:
	if game_session.buy_upgrade(Session.Station.CUSTOMER, upgrade, level):
		GameAudio.play("buy")
