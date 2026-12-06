extends Node
## A shift advances on one clock. The register persists completed shifts and purchases.

signal changed
signal clock_changed

enum Station { BOARD, PAN, CUSTOMER }
enum Phase { IDLE, COUNT_IN, KNIFE, PAN, SERVICE, RESULT }
enum Judgement { NONE, PERFECT, GOOD, MISS }
enum Upgrade { KNIFE, PAN, DISHES }

const BPM: int = 100
const BEAT_SECONDS: float = 60.0 / BPM
const COUNT_BEATS: int = 4
const HALF_BEATS: int = 16
const PAN_BEAT: int = COUNT_BEATS + HALF_BEATS
const END_BEAT: int = PAN_BEAT + HALF_BEATS
const KNIFE_NOTES: Array[int] = [1, 2, 4, 6, 8, 9, 12, 14]
const PAN_NOTES: Array[int] = [1, 3, 5, 7, 9, 11, 13, 15]
const PAN_CENTER := Vector2(512, 322)
const PAN_FOOD_RADII := Vector2(125, 53)
const PAN_TARGET_RADIUS: float = 27.0
const PAN_PREVIEW_RADIUS: float = 10.0
const PAN_TARGETS: Array[Vector2] = [
	Vector2(449, 295), Vector2(512, 284), Vector2(575, 295), Vector2(600, 322),
	Vector2(575, 349), Vector2(512, 358), Vector2(449, 349), Vector2(424, 322),
]
const NOTES_PER_HALF: int = 8
const TOTAL_NOTES: int = NOTES_PER_HALF * 2
const MAX_POINTS: int = NOTES_PER_HALF * 2
const PERFECT_WINDOW: float = 0.075
const GOOD_WINDOW: float = 0.155
const WINDOW_BONUS: float = 0.020
const TIMING_EPSILON: float = 0.000001
const PRICE_PER_DISH: int = 8
const DISH_BONUS: int = 2
const UPGRADE_COSTS: Array[Array] = [[12, 28], [12, 28], [18, 36]]
const UPGRADE_LEVELS: int = 2

const SAVE_VERSION: int = 1
const MAX_SAVE_INT: int = 9007199254740991
const ReleaseProgress := preload("res://scripts/progress_version.gd")

@export var save_path: String = ReleaseProgress.RHYTHM_PATH

var phase: Phase = Phase.IDLE
var elapsed: float = 0.0
var next_note: int = 0
var knife_points: int = 0
var pan_points: int = 0
var perfect_hits: int = 0
var last_judgement: Judgement = Judgement.NONE
var judgement_time: float = 0.0

var money: int = 0
var shifts: int = 0
var dishes_served: int = 0
var upgrade_levels: Array[int] = [0, 0, 0]
var last_result: Dictionary = {}
var save_error: Error = OK

var _primary_valid: bool = false
var _pending_result: Dictionary = {}

@onready var _release_progress: ReleaseProgress = get_node_or_null("/root/ProgressVersion") as ReleaseProgress


func _ready() -> void:
	_load_progress()


func is_playing() -> bool:
	return phase in [Phase.COUNT_IN, Phase.KNIFE, Phase.PAN]


func start_shift() -> bool:
	if not can_process() or phase not in [Phase.IDLE, Phase.RESULT]:
		return false

	elapsed = 0.0
	next_note = 0
	knife_points = 0
	pan_points = 0
	perfect_hits = 0
	last_judgement = Judgement.NONE
	judgement_time = 0.0
	phase = Phase.COUNT_IN
	changed.emit()
	return true


func advance_to(seconds: float) -> void:
	if not can_process() or not is_playing() or not is_finite(seconds):
		return

	elapsed = clampf(seconds, elapsed, END_BEAT * BEAT_SECONDS)
	while next_note < TOTAL_NOTES and elapsed > note_time(next_note) + note_window(next_note) + TIMING_EPSILON:
		_judge(Judgement.MISS)

	var previous: Phase = phase
	if elapsed >= END_BEAT * BEAT_SECONDS:
		phase = Phase.SERVICE
		_pending_result = _calculate_result()
		_commit(_progress())
	elif elapsed >= PAN_BEAT * BEAT_SECONDS:
		phase = Phase.PAN
	elif elapsed >= COUNT_BEATS * BEAT_SECONDS:
		phase = Phase.KNIFE

	if phase != previous:
		changed.emit()
	clock_changed.emit()


func hit_knife() -> Judgement:
	if phase != Phase.KNIFE or next_note >= NOTES_PER_HALF:
		return Judgement.NONE
	return _judge_input(true)


func hit_pan(point: Vector2) -> Judgement:
	if phase != Phase.PAN or next_note < NOTES_PER_HALF or next_note >= TOTAL_NOTES:
		return Judgement.NONE
	var on_target: bool = is_pan_target_hit(next_note, point)
	if not on_target and is_pan_preview_hit(next_note, point):
		return Judgement.NONE
	if not on_target and not is_over_pan(point):
		return Judgement.NONE
	return _judge_input(on_target)


func _judge_input(on_target: bool) -> Judgement:
	if not can_process():
		return Judgement.NONE

	var error: float = absf(note_time(next_note) - elapsed)
	if error > note_window(next_note) + TIMING_EPSILON:
		return Judgement.NONE

	var judgement: Judgement = Judgement.GOOD
	if not on_target:
		judgement = Judgement.MISS
	elif error <= PERFECT_WINDOW + TIMING_EPSILON:
		judgement = Judgement.PERFECT
	_judge(judgement)
	clock_changed.emit()
	return judgement


func note_time(index: int) -> float:
	if index < NOTES_PER_HALF:
		return (COUNT_BEATS + KNIFE_NOTES[index]) * BEAT_SECONDS
	return (PAN_BEAT + PAN_NOTES[index - NOTES_PER_HALF]) * BEAT_SECONDS


static func pan_target(index: int) -> Vector2:
	return PAN_TARGETS[index - NOTES_PER_HALF]


static func is_pan_target_hit(index: int, point: Vector2) -> bool:
	return point.distance_squared_to(pan_target(index)) <= PAN_TARGET_RADIUS * PAN_TARGET_RADIUS


static func is_pan_preview_hit(index: int, point: Vector2) -> bool:
	return index + 1 < TOTAL_NOTES and (
		point.distance_squared_to(pan_target(index + 1)) <= PAN_PREVIEW_RADIUS * PAN_PREVIEW_RADIUS
	)


static func is_over_pan(point: Vector2) -> bool:
	return ((point - PAN_CENTER) / PAN_FOOD_RADII).length_squared() <= 1.0


func note_window(index: int) -> float:
	var tool: Upgrade = Upgrade.KNIFE if index < NOTES_PER_HALF else Upgrade.PAN
	return GOOD_WINDOW + WINDOW_BONUS * upgrade_levels[tool]


func result() -> Dictionary:
	return last_result if phase == Phase.RESULT else _pending_result


func _calculate_result() -> Dictionary:
	var dishes: int = ceili(float(mini(knife_points, pan_points)) / 4.0)
	var tip: int = floori(perfect_hits / 2.0) if dishes > 0 else 0
	return {
		"knife_points": knife_points,
		"pan_points": pan_points,
		"dishes": dishes,
		"tip": tip,
		"income": dishes * (PRICE_PER_DISH + DISH_BONUS * upgrade_levels[Upgrade.DISHES]) + tip,
	}


func settle_shift() -> bool:
	if not can_process() or phase != Phase.SERVICE:
		return false

	var summary: Dictionary = _pending_result
	var progress: Dictionary = _progress()
	progress["money"] = money + int(summary["income"])
	progress["shifts"] = shifts + 1
	progress["dishes_served"] = dishes_served + int(summary["dishes"])
	progress["last_result"] = summary
	progress["pending_result"] = {}
	if not _commit(progress):
		changed.emit()
		return false

	phase = Phase.RESULT
	changed.emit()
	return true


func upgrade_cost(upgrade: int, level: int) -> int:
	if upgrade < 0 or upgrade >= UPGRADE_COSTS.size() or level < 1 or level > UPGRADE_LEVELS:
		return 0
	return int(UPGRADE_COSTS[upgrade][level - 1])


func buy_upgrade(station: int, upgrade: int, level: int) -> bool:
	if not can_process() or station != Station.CUSTOMER or phase != Phase.RESULT:
		return false

	var cost: int = upgrade_cost(upgrade, level)
	if cost == 0 or level != upgrade_levels[upgrade] + 1 or money < cost:
		return false

	var progress: Dictionary = _progress()
	progress["money"] = money - cost
	progress["upgrade_levels"][upgrade] = level
	if not _commit(progress):
		changed.emit()
		return false
	changed.emit()
	return true


func _judge(judgement: Judgement) -> void:
	var points: int = 0
	if judgement == Judgement.PERFECT:
		points = 2
		perfect_hits += 1
	elif judgement == Judgement.GOOD:
		points = 1

	if next_note < NOTES_PER_HALF:
		knife_points += points
	else:
		pan_points += points
	next_note += 1
	last_judgement = judgement
	judgement_time = elapsed


func _progress() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"money": money,
		"shifts": shifts,
		"dishes_served": dishes_served,
		"upgrade_levels": upgrade_levels.duplicate(),
		"last_result": last_result,
		"pending_result": _pending_result,
	}


func _commit(progress: Dictionary) -> bool:
	save_error = _save_progress(progress)
	if save_error != OK:
		push_warning("No se pudo guardar la jornada (%s)." % error_string(save_error))
		return false

	_apply_progress(progress)
	return true


func _save_progress(progress: Dictionary) -> Error:
	if save_path == ReleaseProgress.RHYTHM_PATH:
		if _release_progress == null:
			return ERR_UNCONFIGURED
		if _release_progress.startup_error != OK:
			var reset_error: Error = _release_progress.prepare_current_release()
			if reset_error != OK:
				return reset_error

	var directory_error: Error = DirAccess.make_dir_recursive_absolute(save_path.get_base_dir())
	if directory_error != OK:
		return directory_error

	var pending: String = save_path + ".tmp"
	var file := FileAccess.open(pending, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var written: bool = file.store_string(JSON.stringify(progress, "", true, true))
	file.flush()
	var write_error: Error = file.get_error()
	file.close()
	if not written or write_error != OK:
		return write_error if write_error != OK else ERR_FILE_CANT_WRITE

	if _primary_valid and FileAccess.file_exists(save_path):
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
	if save_path == ReleaseProgress.RHYTHM_PATH:
		save_error = _release_progress.startup_error if _release_progress != null else ERR_UNCONFIGURED
		if save_error != OK:
			return

	var progress: Dictionary = _read_progress(save_path)
	_primary_valid = not progress.is_empty()
	if not _primary_valid:
		progress = _read_progress(save_path + ".bak")
	if progress.is_empty():
		return

	_apply_progress(progress)
	phase = Phase.RESULT
	if not _pending_result.is_empty():
		phase = Phase.SERVICE
		elapsed = END_BEAT * BEAT_SECONDS
		next_note = TOTAL_NOTES
		knife_points = int(_pending_result["knife_points"])
		pan_points = int(_pending_result["pan_points"])


func _apply_progress(progress: Dictionary) -> void:
	money = int(progress["money"])
	shifts = int(progress["shifts"])
	dishes_served = int(progress["dishes_served"])
	upgrade_levels.assign(progress["upgrade_levels"])
	last_result = progress["last_result"]
	_pending_result = progress["pending_result"]


func _read_progress(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("No se pudo leer %s (%s)." % [path, error_string(FileAccess.get_open_error())])
		return {}

	var json := JSON.new()
	if json.parse(file.get_as_text()) == OK and json.data is Dictionary:
		var progress: Dictionary = json.data
		if _valid_progress(progress):
			return progress
	push_warning("El archivo de jornada %s está incompleto o tiene un formato incompatible." % path)
	return {}


func _valid_progress(progress: Dictionary) -> bool:
	if not _is_whole(progress.get("version"), SAVE_VERSION, SAVE_VERSION):
		return false
	if not _is_whole(progress.get("money"), 0, MAX_SAVE_INT):
		return false
	if not _is_whole(progress.get("shifts"), 0, MAX_SAVE_INT) or not _is_whole(progress.get("dishes_served"), 0, MAX_SAVE_INT):
		return false

	var levels: Variant = progress.get("upgrade_levels")
	if not levels is Array or levels.size() != UPGRADE_COSTS.size():
		return false
	for level: Variant in levels:
		if not _is_whole(level, 0, UPGRADE_LEVELS):
			return false

	var summary: Variant = progress.get("last_result")
	var pending: Variant = progress.get("pending_result")
	if not summary is Dictionary or not pending is Dictionary:
		return false
	if int(progress["shifts"]) == 0:
		return summary.is_empty() and _valid_summary(pending)
	return _valid_summary(summary) and (pending.is_empty() or _valid_summary(pending))


func _valid_summary(summary: Dictionary) -> bool:
	if summary.is_empty():
		return false
	return (
		_is_whole(summary.get("knife_points"), 0, MAX_POINTS)
		and _is_whole(summary.get("pan_points"), 0, MAX_POINTS)
		and _is_whole(summary.get("dishes"), 0, 4)
		and _is_whole(summary.get("tip"), 0, NOTES_PER_HALF)
		and _is_whole(summary.get("income"), 0, 4 * (PRICE_PER_DISH + DISH_BONUS * UPGRADE_LEVELS) + NOTES_PER_HALF)
	)


func _is_whole(value: Variant, lower: int, upper: int) -> bool:
	if not (value is int or value is float):
		return false
	var number: float = float(value)
	return number >= lower and number <= upper and number == floorf(number)
