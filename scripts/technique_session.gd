extends Node
## State for one technique-based cooking session. Actions spend resources immediately.

enum Phase { LEARNING, SHOP, TRIAL, ROUND, FINISHED }
enum Method { NONE = -1, TABLE, PAN }

signal changed
signal cooked(method: Method, discovered: bool)
signal ingredients_restored
signal restarted

const PAN_PRICE: int = 4
const RECIPES: Dictionary = {
	Method.TABLE: {"name": "Ensalada", "tool": "Tabla", "turns": 1, "coins": 2, "art": "salad"},
	Method.PAN: {"name": "Sofrito", "tool": "Sartén", "turns": 2, "coins": 3, "art": "sofrito"},
}

var phase: Phase = Phase.LEARNING
var coins: int = 0
var portions: int = 2
var turns: int = 2
var tutorial_plates: int = 0
var has_pan: bool = false
var knows_sofrito: bool = false
var trial_choice: Method = Method.NONE
var round_index: int = -1

var _round_one: Array[Method] = []
var _round_two: Array[Method] = []


func can_cook(method: Method) -> bool:
	if phase not in [Phase.LEARNING, Phase.TRIAL, Phase.ROUND] or not RECIPES.has(method):
		return false
	return portions >= 1 and turns >= int(RECIPES[method]["turns"]) and (method == Method.TABLE or has_pan)


func cook(method: Method) -> bool:
	if not can_cook(method):
		return false
	var recipe: Dictionary = RECIPES[method]
	var discovered: bool = method == Method.PAN and not knows_sofrito
	portions -= 1
	turns -= int(recipe["turns"])
	coins += int(recipe["coins"])
	match phase:
		Phase.LEARNING:
			tutorial_plates += 1
			if tutorial_plates == 2:
				phase = Phase.SHOP
		Phase.TRIAL:
			trial_choice = method
		Phase.ROUND:
			var choices: Array[Method] = _round_one if round_index == 0 else _round_two
			choices.append(method)
	if discovered:
		knows_sofrito = true
	cooked.emit(method, discovered)
	changed.emit()
	return true


func can_buy_pan() -> bool:
	return phase == Phase.SHOP and not has_pan and coins >= PAN_PRICE


func buy_pan() -> bool:
	if not can_buy_pan():
		return false
	coins -= PAN_PRICE
	has_pan = true
	phase = Phase.TRIAL
	_restock(1)
	changed.emit()
	return true


func advance() -> bool:
	match phase:
		Phase.TRIAL:
			phase = Phase.ROUND
			round_index = 0
			_restock(2)
		Phase.ROUND:
			if round_index == 0:
				round_index = 1
				_restock(1)
			else:
				phase = Phase.FINISHED
		_:
			return false
	changed.emit()
	return true


func reset_game() -> void:
	phase = Phase.LEARNING
	coins = 0
	tutorial_plates = 0
	has_pan = false
	knows_sofrito = false
	trial_choice = Method.NONE
	round_index = -1
	_round_one.clear()
	_round_two.clear()
	_restock(2)
	changed.emit()
	restarted.emit()


func round_choices(index: int) -> Array[Method]:
	match index:
		0:
			return _round_one.duplicate()
		1:
			return _round_two.duplicate()
	return []


func _restock(new_portions: int) -> void:
	portions = new_portions
	turns = 2
	ingredients_restored.emit()
