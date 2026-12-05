extends Control
## Connects the technique session to the kitchen UI and existing audio settings.

const Session := preload("res://scripts/technique_session.gd")
const KitchenUI := preload("res://scripts/technique_ui.gd")

@onready var session: Session = $TechniqueSession
@onready var kitchen_ui: KitchenUI = $TechniqueUI


func _ready() -> void:
	kitchen_ui.cook_requested.connect(session.cook)
	kitchen_ui.buy_requested.connect(_buy_pan)
	kitchen_ui.advance_requested.connect(_advance)
	kitchen_ui.reset_requested.connect(session.reset_game)
	kitchen_ui.bind_session(session, $PauseMenu.launcher)
	session.cooked.connect(_play_cooking_cue)


func _play_cooking_cue(method: Session.Method, discovered: bool) -> void:
	var cue: String = "chop" if method == Session.Method.TABLE else "cook"
	GameAudio.play("serve" if discovered else cue)


func _buy_pan() -> void:
	if session.buy_pan():
		GameAudio.play("buy")
		kitchen_ui.focus_pan()


func _advance() -> void:
	if session.advance():
		kitchen_ui.focus_primary()
