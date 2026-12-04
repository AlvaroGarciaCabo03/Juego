extends Node
## Application preferences, separate from future cooking-game progress.
const PATH: String = "user://settings.cfg"
const DEFAULTS: Dictionary = {
	"master": 1.0, "music": 0.8, "sfx": 1.0,
	"fullscreen": false, "vsync": true, "ambient_motion": true
}
var values: Dictionary = DEFAULTS.duplicate()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_preferences()
	apply_preferences()

func load_preferences(path: String = PATH) -> void:
	values = DEFAULTS.duplicate()
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return
	for key: String in DEFAULTS:
		var value: Variant = config.get_value("preferences", key, DEFAULTS[key])
		if key in ["master", "music", "sfx"]:
			if value is float or value is int:
				values[key] = clampf(float(value), 0.0, 1.0)
		elif value is bool:
			values[key] = value

func save_preferences(path: String = PATH) -> Error:
	var config := ConfigFile.new()
	for key: String in values:
		config.set_value("preferences", key, values[key])
	return config.save(path)

func set_preference(key: String, value: Variant) -> Error:
	if not DEFAULTS.has(key):
		return ERR_INVALID_PARAMETER
	values[key] = value
	apply_preferences()
	return save_preferences()

func reset_preferences() -> Error:
	values = DEFAULTS.duplicate()
	apply_preferences()
	return save_preferences()

func apply_preferences() -> void:
	for key: String in ["master", "music", "sfx"]:
		var bus_name: String = {"master": "Master", "music": "Music", "sfx": "SFX"}[key]
		var bus: int = AudioServer.get_bus_index(bus_name)
		if bus >= 0:
			var volume: float = float(values[key])
			AudioServer.set_bus_volume_linear(bus, volume)
			AudioServer.set_bus_mute(bus, volume <= 0.0)
	if DisplayServer.get_name() != "headless":
		var desired: int = DisplayServer.WINDOW_MODE_FULLSCREEN if values["fullscreen"] else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != desired:
			DisplayServer.window_set_mode(desired)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values["vsync"] else DisplayServer.VSYNC_DISABLED)
