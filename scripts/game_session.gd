extends Node
## One order at a time. Gameplay time only advances while this node can process.

signal changed
signal cooking_progress_changed

enum Station { BOARD, PAN, CUSTOMER }
enum Phase { OFFER, PREP, CHOPPED, COOKING, READY }
enum Action { NONE, ACCEPT, CUT, COOK, TURN, SERVE }
enum Upgrade { KNIFE, PAN, DISHES }

const TURN_START: float = 0.35
const TURN_END: float = 0.80
const JOURNEY_GOAL: int = 24
const MUSHROOM_UNLOCK: int = 4
const RICE_UNLOCK: int = 12

const SAVE_VERSION: int = 1
const SAVE_INTERVAL: float = 1.0
const MAX_SAVE_INT: int = 9007199254740991
const RECIPES: Array[Dictionary] = [
	{"name": "Verduras salteadas", "cuts": 4, "seconds": 8.0, "price": 12, "tip": 3},
	{"name": "Setas al ajillo", "cuts": 6, "seconds": 10.0, "price": 20, "tip": 5},
	{"name": "Arroz de la huerta", "cuts": 8, "seconds": 12.0, "price": 32, "tip": 8},
]
const UPGRADE_NAMES: Array[String] = ["Cuchillo", "Sartén", "Vajilla"]
const UPGRADE_COSTS: Array[Array] = [[24, 78], [36, 100], [48, 130]]
const UPGRADE_LEVELS: int = 2
const PAN_REDUCTION: float = 0.15
const DISH_BONUS: int = 4

@export var save_path: String = "user://cooking_progress.json"

var phase: Phase = Phase.OFFER
var cuts: int = 0
var cook_elapsed: float = 0.0
var turned: bool = false
var money: int = 0
var served: int = 0
var upgrade_levels: Array[int] = [0, 0, 0]
var last_payment: int = 0
var save_error: Error = OK

var _dirty: bool = false
var _primary_valid: bool = false
var _checkpoint_elapsed: float = 0.0


func _ready() -> void:
	_load_progress()
	set_process(phase == Phase.COOKING)


func _process(delta: float) -> void:
	cook_elapsed = minf(cook_elapsed + delta, cook_seconds())
	_dirty = true
	if cook_elapsed >= cook_seconds():
		phase = Phase.READY
		_commit()
		return

	_checkpoint_elapsed += delta
	if _checkpoint_elapsed >= SAVE_INTERVAL:
		_checkpoint()
	cooking_progress_changed.emit()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_EXIT_TREE]:
		_checkpoint()


func recipe() -> Dictionary:
	return RECIPES[_recipe_index(served)]


func cook_seconds() -> float:
	return float(recipe()["seconds"]) * (1.0 - PAN_REDUCTION * upgrade_levels[Upgrade.PAN])


func cook_fraction() -> float:
	return cook_elapsed / cook_seconds()


func can_turn() -> bool:
	var fraction: float = cook_fraction()
	return phase == Phase.COOKING and not turned and fraction >= TURN_START and fraction <= TURN_END


func payment() -> int:
	var order: Dictionary = recipe()
	var price: int = int(order["price"]) + DISH_BONUS * upgrade_levels[Upgrade.DISHES]
	return price + int(order["tip"]) if turned else price


func action_for_station(station: int) -> Action:
	match phase:
		Phase.OFFER:
			if station == Station.CUSTOMER:
				return Action.ACCEPT
		Phase.PREP:
			if station == Station.BOARD:
				return Action.CUT
		Phase.CHOPPED:
			if station == Station.PAN:
				return Action.COOK
		Phase.COOKING:
			if station == Station.PAN and can_turn():
				return Action.TURN
		Phase.READY:
			if station == Station.CUSTOMER:
				return Action.SERVE
	return Action.NONE


func perform_action(station: int, action: Action) -> bool:
	if not can_process() or action == Action.NONE or action_for_station(station) != action:
		return false

	match action:
		Action.ACCEPT:
			last_payment = 0
			phase = Phase.PREP
		Action.CUT:
			var required: int = int(recipe()["cuts"])
			cuts = mini(cuts + 1 + upgrade_levels[Upgrade.KNIFE], required)
			if cuts == required:
				phase = Phase.CHOPPED
		Action.COOK:
			phase = Phase.COOKING
		Action.TURN:
			turned = true
		Action.SERVE:
			last_payment = payment()
			money += last_payment
			served += 1
			cuts = 0
			cook_elapsed = 0.0
			turned = false
			phase = Phase.OFFER
	_commit()
	return true


func upgrade_cost(upgrade: int) -> int:
	if upgrade < 0 or upgrade >= UPGRADE_COSTS.size():
		return 0
	var level: int = upgrade_levels[upgrade]
	return int(UPGRADE_COSTS[upgrade][level]) if level < UPGRADE_LEVELS else 0


func buy_upgrade(station: int, upgrade: int) -> bool:
	var cost: int = upgrade_cost(upgrade)
	if not can_process() or station != Station.CUSTOMER or phase != Phase.OFFER or cost == 0 or money < cost:
		return false

	money -= cost
	upgrade_levels[upgrade] += 1
	_commit()
	return true


func _commit() -> void:
	_dirty = true
	set_process(phase == Phase.COOKING)
	_checkpoint()
	changed.emit()


func _checkpoint() -> void:
	if not _dirty:
		return

	var previous_error: Error = save_error
	save_error = _save_progress()
	_dirty = save_error != OK
	_checkpoint_elapsed = 0.0
	if _dirty and save_error != previous_error:
		push_warning("No se pudo guardar la partida (%s)." % error_string(save_error))


func _save_progress() -> Error:
	var directory_error: Error = DirAccess.make_dir_recursive_absolute(save_path.get_base_dir())
	if directory_error != OK:
		return directory_error

	var data: Dictionary = {
		"version": SAVE_VERSION,
		"phase": phase,
		"cuts": cuts,
		"cook_elapsed": cook_elapsed,
		"turned": turned,
		"money": money,
		"served": served,
		"upgrade_levels": upgrade_levels,
	}
	var pending: String = save_path + ".tmp"
	var file := FileAccess.open(pending, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var written: bool = file.store_string(JSON.stringify(data, "", true, true))
	file.flush()
	var write_error: Error = file.get_error()
	file.close()
	if not written or write_error != OK:
		return write_error if write_error != OK else ERR_FILE_CANT_WRITE

	if _primary_valid and FileAccess.file_exists(save_path):
		# Preserve the last complete save before replacing the primary file.
		var backup_pending: String = save_path + ".bak.tmp"
		var backup_error: Error = DirAccess.copy_absolute(save_path, backup_pending)
		if backup_error != OK:
			return backup_error
		backup_error = DirAccess.rename_absolute(backup_pending, save_path + ".bak")
		if backup_error != OK:
			return backup_error

	var replace_error: Error = DirAccess.rename_absolute(pending, save_path)
	if replace_error == OK:
		_primary_valid = true
	return replace_error


func _load_progress() -> void:
	var data: Dictionary = _read_progress(save_path)
	_primary_valid = not data.is_empty()
	if not _primary_valid:
		data = _read_progress(save_path + ".bak")
	if data.is_empty():
		return

	phase = int(data["phase"]) as Phase
	cuts = int(data["cuts"])
	cook_elapsed = float(data["cook_elapsed"])
	turned = bool(data["turned"])
	money = int(data["money"])
	served = int(data["served"])
	upgrade_levels.assign(data["upgrade_levels"])


func _read_progress(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("No se pudo leer %s (%s)." % [path, error_string(FileAccess.get_open_error())])
		return {}

	var json := JSON.new()
	if json.parse(file.get_as_text()) == OK and json.data is Dictionary:
		var data: Dictionary = json.data
		if _valid_progress(data):
			return data
	push_warning("El archivo de partida %s está incompleto o tiene un formato incompatible." % path)
	return {}


func _valid_progress(data: Dictionary) -> bool:
	if not _is_whole(data.get("version"), SAVE_VERSION, SAVE_VERSION):
		return false
	if not _is_whole(data.get("phase"), Phase.OFFER, Phase.READY):
		return false
	if not _is_whole(data.get("served"), 0, MAX_SAVE_INT) or not _is_whole(data.get("money"), 0, MAX_SAVE_INT):
		return false

	var levels: Variant = data.get("upgrade_levels")
	if not levels is Array or levels.size() != UPGRADE_NAMES.size():
		return false
	for level: Variant in levels:
		if not _is_whole(level, 0, UPGRADE_LEVELS):
			return false

	var order: Dictionary = RECIPES[_recipe_index(int(data["served"]))]
	var required: int = int(order["cuts"])
	var duration: float = float(order["seconds"]) * (1.0 - PAN_REDUCTION * int(levels[Upgrade.PAN]))
	var elapsed: Variant = data.get("cook_elapsed")
	var saved_turned: Variant = data.get("turned")
	if not (elapsed is float or elapsed is int) or not is_finite(float(elapsed)) or not saved_turned is bool:
		return false
	if not _is_whole(data.get("cuts"), 0, required):
		return false

	var saved_cuts: int = int(data["cuts"])
	var saved_elapsed: float = float(elapsed)
	match int(data["phase"]):
		Phase.OFFER:
			return saved_cuts == 0 and saved_elapsed == 0.0 and not saved_turned
		Phase.PREP:
			return saved_cuts < required and saved_elapsed == 0.0 and not saved_turned
		Phase.CHOPPED:
			return saved_cuts == required and saved_elapsed == 0.0 and not saved_turned
		Phase.COOKING:
			return (
				saved_cuts == required and saved_elapsed >= 0.0 and saved_elapsed < duration
				and (not saved_turned or saved_elapsed / duration >= TURN_START)
			)
		Phase.READY:
			return saved_cuts == required and is_equal_approx(saved_elapsed, duration)
	return false


func _is_whole(value: Variant, lower: int, upper: int) -> bool:
	if not (value is int or value is float):
		return false
	var number: float = float(value)
	return number >= lower and number <= upper and number == floorf(number)


func _recipe_index(completed: int) -> int:
	if completed < MUSHROOM_UNLOCK:
		return 0
	if completed < RICE_UNLOCK:
		return (completed - MUSHROOM_UNLOCK + 1) % 2
	return (completed - RICE_UNLOCK + 2) % 3
