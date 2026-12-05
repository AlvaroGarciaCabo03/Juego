extends SceneTree

const ReleaseProgress := preload("res://scripts/progress_version.gd")
const PROGRESS_FILES: Array[String] = [
	"rhythm_progress.json", "rhythm_progress.json.bak", "rhythm_progress.json.tmp", "rhythm_progress.json.bak.tmp",
	"cooking_progress.json", "cooking_progress.json.bak", "cooking_progress.json.tmp", "cooking_progress.json.bak.tmp",
]
const MARKER: String = "progress_version.txt"

var failures: int = 0
var profile: String


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var release_manager: ReleaseProgress = root.get_node("ProgressVersion") as ReleaseProgress
	var release_id: String = ProjectSettings.get_setting("application/config/version")
	check(release_manager.startup_error == OK and not release_id.is_empty(), "El arranque debe preparar la versión configurada")
	check(FileAccess.get_file_as_string("user://" + MARKER) == release_id, "El perfil debe registrar la versión jugable")

	profile = "user://version_reset_smoke_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	if DirAccess.make_dir_absolute(profile) != OK:
		push_error("No se pudo crear el perfil aislado de prueba")
		quit(1)
		return

	seed_and_check_first_release()
	check_reopen_and_release_change()
	check_failed_reset_and_retry()

	for name: String in [MARKER, "settings.cfg", "notes.txt"]:
		check(DirAccess.remove_absolute(profile.path_join(name)) == OK, "No se pudo limpiar %s de la prueba" % name)
	check(DirAccess.remove_absolute(profile.path_join("captures")) == OK, "No se pudo limpiar la carpeta ajena de prueba")
	check(DirAccess.remove_absolute(profile) == OK, "No se pudo limpiar el perfil aislado")
	print("Version reset smoke, fallos: ", failures)
	quit(1 if failures else 0)


func seed_and_check_first_release() -> void:
	for name: String in PROGRESS_FILES:
		write_file(name, "progreso anterior")
	write_file("settings.cfg", "[preferences]\nmaster=0.25\nfullscreen=true\n")
	write_file("notes.txt", "archivo ajeno")
	check(DirAccess.make_dir_absolute(profile.path_join("captures")) == OK, "No se pudo preparar la carpeta ajena")
	check(ReleaseProgress.prepare_directory(profile, "testing-1") == OK, "El primer arranque debe limpiar el progreso previo")
	check_progress_cleared()
	check(FileAccess.get_file_as_string(profile.path_join(MARKER)) == "testing-1", "Debe registrar la primera versión")
	check(FileAccess.get_file_as_string(profile.path_join("settings.cfg")) == "[preferences]\nmaster=0.25\nfullscreen=true\n", "Debe conservar los ajustes")
	check(FileAccess.get_file_as_string(profile.path_join("notes.txt")) == "archivo ajeno", "Debe conservar archivos ajenos")
	check(DirAccess.dir_exists_absolute(profile.path_join("captures")), "Debe conservar carpetas ajenas")


func check_reopen_and_release_change() -> void:
	write_file("rhythm_progress.json", "partida actual")
	check(ReleaseProgress.prepare_directory(profile, "testing-1") == OK, "Debe poder reabrirse en la misma versión")
	check(FileAccess.get_file_as_string(profile.path_join("rhythm_progress.json")) == "partida actual", "Reabrir la misma versión conserva la partida")

	check(DirAccess.remove_absolute(profile.path_join("rhythm_progress.json")) == OK, "No se pudo simular la falta del guardado principal")
	write_file("rhythm_progress.json.bak", "respaldo anterior")
	write_file("rhythm_progress.json.bak.tmp", "respaldo a medio escribir")
	write_file("cooking_progress.json.tmp", "guardado a medio escribir")
	check(ReleaseProgress.prepare_directory(profile, "testing-2") == OK, "El cambio de versión debe limpiar incluso si falta el archivo principal")
	check_progress_cleared()
	check(FileAccess.get_file_as_string(profile.path_join(MARKER)) == "testing-2", "Debe registrar la segunda versión")


func check_failed_reset_and_retry() -> void:
	var occupied_path: String = profile.path_join("rhythm_progress.json.bak")
	check(DirAccess.make_dir_absolute(occupied_path) == OK, "No se pudo simular el fallo de borrado")
	check(ReleaseProgress.prepare_directory(profile, "testing-3") != OK, "Una carpeta en la ruta de respaldo debe impedir completar el reinicio")
	check(DirAccess.dir_exists_absolute(occupied_path), "El reinicio no debe borrar carpetas")
	check(FileAccess.get_file_as_string(profile.path_join(MARKER)) == "testing-2", "El fallo no debe registrar la nueva versión")
	check(DirAccess.remove_absolute(occupied_path) == OK, "No se pudo retirar el bloqueo de prueba")
	check(ReleaseProgress.prepare_directory(profile, "testing-3") == OK, "El reinicio debe reintentarse con el bloqueo resuelto")
	check(FileAccess.get_file_as_string(profile.path_join(MARKER)) == "testing-3", "El reintento debe registrar la versión")


func check_progress_cleared() -> void:
	for name: String in PROGRESS_FILES:
		check(not FileAccess.file_exists(profile.path_join(name)), "El reinicio debe borrar %s" % name)


func write_file(name: String, contents: String) -> void:
	var file: FileAccess = FileAccess.open(profile.path_join(name), FileAccess.WRITE)
	if file == null:
		check(false, "No se pudo crear el archivo de prueba %s" % name)
		return
	check(file.store_string(contents), "No se pudo escribir el archivo de prueba %s" % name)
	file.close()


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
