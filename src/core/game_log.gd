extends Node
## Log do jogo, separado por nível (CA03) e sem dados sensíveis (CA04).
##
## Autoload `GameLog`. Cada linha vai para o console e para `user://logs/fragmentos.log`.
## O log da sessão anterior é mantido em `fragmentos.anterior.log`.

enum Level { ERROR, WARNING, INFO }

const LOG_DIR := "user://logs"
const LOG_FILE := "user://logs/fragmentos.log"
const PREVIOUS_LOG_FILE := "user://logs/fragmentos.anterior.log"
const LEVEL_LABELS: Dictionary = {
	Level.ERROR: "ERRO",
	Level.WARNING: "AVISO",
	Level.INFO: "INFO",
}

## Nível mais detalhado que ainda é registrado.
var verbosity: Level = Level.INFO
## Quantos erros foram registrados nesta sessão (a autoverificação usa para decidir se
## passou).
var errors_logged: int = 0

var _file: FileAccess = null
var _sanitizer: LogSanitizer = LogSanitizer.new()


func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sanitizer.add_known_dir(OS.get_user_data_dir(), "user://")
	_sanitizer.add_known_dir(ProjectSettings.globalize_path("res://"), "res://")
	_sanitizer.add_known_dir(OS.get_executable_path().get_base_dir(), "<jogo>")
	_sanitizer.add_known_dir(_home_dir(), "~")
	_open_file()
	var version: String = ProjectSettings.get_setting("application/config/version", "dev")
	info("log", "Sessão iniciada. Versão %s." % version)


func _exit_tree() -> void:
	if _file != null:
		_file.close()
		_file = null


func error(tag: String, message: String) -> void:
	errors_logged += 1
	_write(Level.ERROR, tag, message)


func warning(tag: String, message: String) -> void:
	_write(Level.WARNING, tag, message)


func info(tag: String, message: String) -> void:
	_write(Level.INFO, tag, message)


func _write(level: Level, tag: String, message: String) -> void:
	if level > verbosity:
		return
	var line := (
		"%s [%s] %s: %s"
		% [
			Time.get_datetime_string_from_system(),
			LEVEL_LABELS[level],
			tag,
			_sanitizer.sanitize(message),
		]
	)
	match level:
		Level.ERROR:
			push_error(line)
		Level.WARNING:
			push_warning(line)
		_:
			print(line)
	if _file != null:
		_file.store_line(line)
		# Grava na hora: se o jogo fechar de repente, as últimas linhas não se perdem.
		_file.flush()


func _open_file() -> void:
	var dir_error := DirAccess.make_dir_recursive_absolute(LOG_DIR)
	if dir_error != OK:
		push_warning("GameLog: não foi possível criar a pasta de logs (erro %d)." % dir_error)
		return
	if FileAccess.file_exists(LOG_FILE):
		if FileAccess.file_exists(PREVIOUS_LOG_FILE):
			DirAccess.remove_absolute(PREVIOUS_LOG_FILE)
		var rename_error := DirAccess.rename_absolute(LOG_FILE, PREVIOUS_LOG_FILE)
		if rename_error != OK:
			push_warning(
				"GameLog: não foi possível guardar o log anterior (erro %d)." % rename_error
			)
	_file = FileAccess.open(LOG_FILE, FileAccess.WRITE)
	if _file == null:
		push_warning(
			(
				"GameLog: não foi possível abrir o arquivo de log (erro %d); só o console será usado."
				% FileAccess.get_open_error()
			)
		)


func _home_dir() -> String:
	var home := OS.get_environment("USERPROFILE")
	if home.is_empty():
		home = OS.get_environment("HOME")
	return home
