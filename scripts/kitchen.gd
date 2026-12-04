extends Control
## Three first-person views with ambient idle motion. The artwork contains the navigation labels;
## actual Godot buttons provide click, keyboard focus and hover interactions.

const ART: Texture2D = preload("res://assets/kitchen_concept.png")
const STATIONS: Array[String] = ["Tabla", "Sartén", "Cliente"]
var current_station: int = 0
var panel_texture := AtlasTexture.new()
@onready var artwork: TextureRect = $Artwork
@onready var navigation: HBoxContainer = $Navigation

func _ready() -> void:
	panel_texture.atlas = ART
	artwork.texture = panel_texture
	for index: int in range(navigation.get_child_count()):
		var button := navigation.get_child(index) as Button
		button.pressed.connect(show_station.bind(index))
		button.tooltip_text = STATIONS[index]
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	show_station(0)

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
