class_name LogSanitizer
extends RefCounted
## Tira de uma mensagem de log os caminhos de pasta do sistema (CA04).
##
## Pastas conhecidas viram um apelido ("user://", "res://", "~"). Qualquer outro caminho
## absoluto que sobrar perde as pastas e mantém só o nome do arquivo.

const GENERIC_TOKEN := "<caminho>/"

## Caminho absoluto Unix: começa com "/" que não faz parte de "res://", "~/" ou de uma URL.
const UNIX_PATH_PATTERN := "(?<![\\w:/.~>])/(?:[^/\\s\"']+/)+"
## Caminho absoluto Windows: letra de unidade seguida de pastas (que podem ter espaços).
const WINDOWS_PATH_PATTERN := "(?<![\\w])[A-Za-z]:[\\\\/](?:[^\\\\/\"'\\n]+[\\\\/])+"

var _known_dirs: Array[PackedStringArray] = []
var _unix_regex: RegEx = RegEx.new()
var _windows_regex: RegEx = RegEx.new()


func _init() -> void:
	var unix_error := _unix_regex.compile(UNIX_PATH_PATTERN)
	var windows_error := _windows_regex.compile(WINDOWS_PATH_PATTERN)
	if unix_error != OK or windows_error != OK:
		push_error("LogSanitizer: padrão de caminho inválido; caminhos genéricos não serão limpos.")


## Registra uma pasta conhecida e o apelido que entra no lugar dela.
## Registre da pasta mais específica para a mais geral.
func add_known_dir(absolute_dir: String, alias: String) -> void:
	var dir := absolute_dir.strip_edges().trim_suffix("/").trim_suffix("\\")
	# Pastas curtas demais ("/", "C:") trocariam texto que não é caminho.
	if dir.length() < 4:
		return
	_known_dirs.append(PackedStringArray([dir, alias]))
	var windows_style := dir.replace("/", "\\")
	if windows_style != dir:
		_known_dirs.append(PackedStringArray([windows_style, alias]))


## Devolve a mensagem sem caminhos de pasta do sistema. O(n * d), com n o tamanho da
## mensagem e d o número de pastas conhecidas (constante e pequeno).
func sanitize(message: String) -> String:
	var clean := message
	for entry: PackedStringArray in _known_dirs:
		var dir := entry[0]
		var alias := entry[1]
		var alias_with_separator := alias if alias.ends_with("/") else alias + "/"
		clean = clean.replace(dir + "/", alias_with_separator)
		clean = clean.replace(dir + "\\", alias_with_separator)
		clean = clean.replace(dir, alias)
	if _windows_regex.is_valid():
		clean = _windows_regex.sub(clean, GENERIC_TOKEN, true)
	if _unix_regex.is_valid():
		clean = _unix_regex.sub(clean, GENERIC_TOKEN, true)
	return clean
