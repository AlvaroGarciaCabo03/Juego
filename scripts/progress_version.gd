extends Node
## Prepares the default progress files for the running release before any scene loads.

const VERSION_SETTING: String = "application/config/version"
const MARKER_NAME: String = "progress_version.txt"
const RHYTHM_NAME: String = "rhythm_progress.json"
const RHYTHM_PATH: String = "user://" + RHYTHM_NAME
const PROGRESS_NAMES: Array[String] = [RHYTHM_NAME, "cooking_progress.json"]
const PROGRESS_SUFFIXES: Array[String] = ["", ".bak", ".tmp", ".bak.tmp"]

var startup_error: Error = ERR_UNCONFIGURED


func _ready() -> void:
	prepare_current_release()


## The default save stays unavailable until preparation succeeds.
func prepare_current_release() -> Error:
	var release_version: String = ProjectSettings.get_setting(VERSION_SETTING, "")
	startup_error = prepare_directory("user://", release_version)
	if startup_error != OK:
		push_warning("No se pudo preparar el progreso de la versión %s (%s)." % [release_version, error_string(startup_error)])
	return startup_error


## Resets the known progress files when the release marker differs or is missing.
static func prepare_directory(path: String, release_version: String) -> Error:
	if release_version.is_empty():
		return ERR_UNCONFIGURED
	var directory: DirAccess = DirAccess.open(path)
	if directory == null:
		return DirAccess.get_open_error()
	if directory.dir_exists(MARKER_NAME) or directory.is_link(MARKER_NAME):
		return ERR_FILE_BAD_PATH

	var marker_path: String = path.path_join(MARKER_NAME)
	if directory.file_exists(MARKER_NAME):
		var marker: FileAccess = FileAccess.open(marker_path, FileAccess.READ)
		if marker == null:
			return FileAccess.get_open_error()
		var recorded_version: String = marker.get_as_text()
		marker.close()
		if recorded_version == release_version:
			return OK

	for name: String in PROGRESS_NAMES:
		for suffix: String in PROGRESS_SUFFIXES:
			var save_name: String = name + suffix
			if directory.dir_exists(save_name):
				return ERR_FILE_BAD_PATH
			if directory.file_exists(save_name) or directory.is_link(save_name):
				var remove_error: Error = directory.remove(save_name)
				if remove_error != OK:
					return remove_error

	# Write the marker last so a failed reset is retried on the next launch.
	var pending_name: String = "%s.%d.tmp" % [MARKER_NAME, OS.get_process_id()]
	if directory.is_link(pending_name):
		return ERR_FILE_BAD_PATH
	var pending: FileAccess = FileAccess.open(path.path_join(pending_name), FileAccess.WRITE)
	if pending == null:
		return FileAccess.get_open_error()
	var written: bool = pending.store_string(release_version)
	pending.flush()
	var write_error: Error = pending.get_error()
	pending.close()
	if not written or write_error != OK:
		directory.remove(pending_name)
		return write_error if write_error != OK else ERR_FILE_CANT_WRITE
	var rename_error: Error = directory.rename(pending_name, MARKER_NAME)
	if rename_error != OK:
		directory.remove(pending_name)
	return rename_error
