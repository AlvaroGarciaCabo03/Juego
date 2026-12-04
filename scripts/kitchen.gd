extends Control
## Connects the three first-person views to the session and its HUD.

const Session := preload("res://scripts/game_session.gd")
const GameplayUI := preload("res://scripts/gameplay_ui.gd")
const ART: Texture2D = preload("res://assets/kitchen_concept.png")
const STATIONS: Array[String] = ["Tabla", "Sartén", "Cliente"]
const ACTION_SOUNDS: Dictionary = {
	Session.Action.ACCEPT: "accept",
	Session.Action.CUT: "chop",
	Session.Action.COOK: "cook",
	Session.Action.TURN: "turn",
	Session.Action.SERVE: "serve",
}

var current_station: int = 0
var panel_texture := AtlasTexture.new()

@onready var artwork: TextureRect = $Artwork
@onready var navigation: HBoxContainer = $Navigation
@onready var game_session: Session = $GameSession
@onready var gameplay_ui: GameplayUI = $GameplayUI


func _ready() -> void:
	panel_texture.atlas = ART
	artwork.texture = panel_texture
	gameplay_ui.bind_session(game_session)
	gameplay_ui.action_requested.connect(_perform_action)
	gameplay_ui.upgrade_requested.connect(_buy_upgrade)
	gameplay_ui.navigation_focus_requested.connect(_focus_station)
	for index: int in range(navigation.get_child_count()):
		var button := navigation.get_child(index) as Button
		button.pressed.connect(show_station.bind(index))
		button.tooltip_text = STATIONS[index]
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	show_station(0)
	_focus_station()


func show_station(index: int) -> void:
	if index < 0 or index >= STATIONS.size():
		return
	current_station = index
	$Ambience.select_station(index)
	var panel_height: float = ART.get_height() / 3.0
	panel_texture.region = Rect2(0, index * panel_height, ART.get_width(), panel_height)
	for child_index: int in range(navigation.get_child_count()):
		var button := navigation.get_child(child_index) as Button
		button.set_pressed_no_signal(child_index == index)
	gameplay_ui.show_station(index)


func _perform_action(action: Session.Action) -> void:
	if game_session.perform_action(current_station, action):
		GameAudio.play(ACTION_SOUNDS[action])


func _buy_upgrade(upgrade: int) -> void:
	if game_session.buy_upgrade(current_station, upgrade):
		GameAudio.play("buy")


func _focus_station() -> void:
	var button := navigation.get_child(current_station) as Button
	button.grab_focus()
