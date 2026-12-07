class_name SaveStore
extends RefCounted
## Os 3 espaços de salvamento no disco (RF11) e a troca de saves entre computadores
## (RF11.3), sem internet: exportar copia um espaço para uma pasta visível; importar lê os
## arquivos dessa pasta.
##
## Cada save é um JSON só de dados: nada dele é executado. A leitura tem limite de tamanho
## e passa por `SaveGame.from_dict`, que confere campo a campo. A gravação é atômica: o
## arquivo novo é escrito ao lado e só então troca o antigo, então um save nunca fica pela
## metade se o jogo fechar no meio.

const SLOT_COUNT: int = 3
const MAX_FILE_BYTES: int = 262144
const DEFAULT_DIRECTORY: String = "user://saves"
const FALLBACK_EXPORT_DIRECTORY: String = "user://exportados"
const SLOT_FILE: String = "espaco_%d.json"
const EXPORT_FILE: String = "fragmentos_espaco_%d.json"
const TEMP_SUFFIX: String = ".tmp"
const BACKUP_SUFFIX: String = ".bak"
## Nomes que a importação aceita: letras (com acento), números, espaço, ponto, traço,
## sublinhado e parênteses, com a extensão .json em qualquer caixa. Assim entram a cópia
## do Windows ("... - Cópia.json") e o download repetido ("... (1).json"). Nenhum desses
## caracteres separa pastas, e os nomes vêm da própria pasta, então nada sai dela.
const IMPORT_NAME_PATTERN: String = "^[\\p{L}\\p{N} _.()-]{1,80}\\.[jJ][sS][oO][nN]$"
const MAX_IMPORT_FILES: int = 50

## Onde ficam os espaços. Os testes apontam para outra pasta.
var directory: String
## Para onde exportar e de onde importar.
var export_directory: String


func _init(slots_directory: String = DEFAULT_DIRECTORY, exports_directory: String = "") -> void:
	directory = slots_directory
	export_directory = exports_directory if not exports_directory.is_empty() else default_exports()


## A pasta de exportação padrão: Documentos/Fragmentos, ou uma pasta do jogo se o sistema
## não tiver Documentos.
static func default_exports() -> String:
	var documents := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	return (
		documents.path_join("Fragmentos") if not documents.is_empty() else FALLBACK_EXPORT_DIRECTORY
	)


static func is_slot(slot: int) -> bool:
	return slot >= 0 and slot < SLOT_COUNT


func path_of(slot: int) -> String:
	return directory.path_join(SLOT_FILE % (slot + 1))


## Diz se o espaço `slot` tem save. Se o jogo fechou no meio de uma troca e só sobrou a
## cópia de segurança, ela volta a ser o save antes da resposta.
func has(slot: int) -> bool:
	if not is_slot(slot):
		return false
	var path := path_of(slot)
	if not FileAccess.file_exists(path) and FileAccess.file_exists(path + BACKUP_SUFFIX):
		if DirAccess.rename_absolute(path + BACKUP_SUFFIX, path) != OK:
			GameLog.error("save", "A cópia de segurança de %s não voltou." % path)
	return FileAccess.file_exists(path)


## Lê o espaço `slot`. Devolve `null`, com o motivo em `problems`, se não há save legível.
func read(slot: int, problems: PackedStringArray) -> SaveGame:
	if not has(slot):
		problems.append("espaço %d vazio" % (slot + 1))
		return null
	return read_file(path_of(slot), problems)


## Grava `game` no espaço `slot`. Devolve vazio, ou o motivo da falha.
func write(slot: int, game: SaveGame) -> String:
	if not is_slot(slot) or game == null:
		return "Espaço inválido."
	return _write_atomic(path_of(slot), JSON.stringify(game.to_dict(), "\t"))


## Apaga o espaço `slot`, com a cópia de segurança, para ela não voltar no lugar dele.
## Devolve falso se não havia o que apagar ou se falhou.
func erase(slot: int) -> bool:
	if not has(slot):
		return false
	var path := path_of(slot)
	if FileAccess.file_exists(path + BACKUP_SUFFIX):
		DirAccess.remove_absolute(path + BACKUP_SUFFIX)
	return DirAccess.remove_absolute(path) == OK


## O espaço salvo por último, pela data gravada nele, ou -1.
func latest() -> int:
	var best := -1
	var best_time := -1
	for slot: int in SLOT_COUNT:
		var game := read(slot, PackedStringArray())
		if game != null and game.saved_at > best_time:
			best = slot
			best_time = game.saved_at
	return best


## "Nível 3 · Sala de testes · 12 min", "vazio" ou "ilegível".
func summary(slot: int) -> String:
	if not has(slot):
		return "vazio"
	var game := read(slot, PackedStringArray())
	return game.summary() if game != null else "ilegível"


## A pasta de exportação, como o sistema a mostra.
func export_folder() -> String:
	return ProjectSettings.globalize_path(export_directory)


## Se já há na pasta de exportação um arquivo com o nome que o espaço `slot` usaria.
func export_exists(slot: int) -> bool:
	return is_slot(slot) and FileAccess.file_exists(_export_path(slot))


## Copia o espaço `slot` para a pasta de exportação. Devolve o caminho do arquivo, ou vazio
## (com o motivo em `problems`).
func export_slot(slot: int, problems: PackedStringArray) -> String:
	var game := read(slot, problems)
	if game == null:
		return ""
	var made := DirAccess.make_dir_recursive_absolute(export_directory)
	if made != OK:
		problems.append("não foi possível criar a pasta de exportação (erro %d)" % made)
		return ""
	var path := _export_path(slot)
	var failure := _write_atomic(path, JSON.stringify(game.to_dict(), "\t"))
	if not failure.is_empty():
		problems.append(failure)
		return ""
	return ProjectSettings.globalize_path(path)


## Os arquivos .json da pasta de exportação que podem ser importados, em ordem. Nomes fora
## do padrão são ignorados, então nenhum caminho sai da pasta.
func import_names() -> PackedStringArray:
	var names := PackedStringArray()
	var folder := DirAccess.open(export_directory)
	if folder == null:
		return names
	var pattern := RegEx.create_from_string(IMPORT_NAME_PATTERN)
	for file_name: String in folder.get_files():
		if pattern.search(file_name) != null and names.size() < MAX_IMPORT_FILES:
			names.append(file_name)
	names.sort()
	return names


## Lê o arquivo `file_name` da pasta de exportação e grava no espaço `slot`. Devolve vazio,
## ou o motivo da recusa.
func import_into(file_name: String, slot: int, problems: PackedStringArray) -> String:
	if not is_slot(slot):
		return "Espaço inválido."
	if not import_names().has(file_name):
		return "Arquivo não encontrado na pasta de importação."
	var game := read_file(export_directory.path_join(file_name), problems)
	if game == null:
		return "Arquivo recusado: %s." % "; ".join(problems)
	return write(slot, game)


## Lê e confere um save do disco. Devolve `null`, com o motivo em `problems`, se o arquivo
## não abre, é grande demais, não é JSON ou não é um save deste jogo.
static func read_file(path: String, problems: PackedStringArray) -> SaveGame:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		problems.append("não foi possível abrir o arquivo (erro %d)" % FileAccess.get_open_error())
		return null
	if file.get_length() > MAX_FILE_BYTES:
		problems.append("arquivo grande demais")
		return null
	return parse(file.get_as_text(), problems)


## Confere um save em texto.
static func parse(text: String, problems: PackedStringArray) -> SaveGame:
	var json := JSON.new()
	if text.length() > MAX_FILE_BYTES or json.parse(text) != OK or not json.data is Dictionary:
		problems.append("arquivo ilegível")
		return null
	return SaveGame.from_dict(json.data as Dictionary, problems)


func _export_path(slot: int) -> String:
	return export_directory.path_join(EXPORT_FILE % (slot + 1))


# Escreve ao lado e troca: o arquivo anterior só sai quando o novo está completo.
func _write_atomic(path: String, text: String) -> String:
	var made := DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if made != OK:
		return "Não foi possível criar a pasta dos saves (erro %d)." % made
	var temp := path + TEMP_SUFFIX
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return "Não foi possível gravar (erro %d)." % FileAccess.get_open_error()
	file.store_string(text)
	var failed := file.get_error() != OK
	file.close()
	if failed:
		DirAccess.remove_absolute(temp)
		return "Falha ao gravar o arquivo."
	# Nem todo sistema troca por cima de um arquivo que existe: o antigo vira cópia de
	# segurança antes e só é apagado depois que o novo tomou o lugar.
	var backup := path + BACKUP_SUFFIX
	var had_old := FileAccess.file_exists(path)
	if had_old:
		DirAccess.remove_absolute(backup)
		if DirAccess.rename_absolute(path, backup) != OK:
			DirAccess.remove_absolute(temp)
			return "Não foi possível trocar o save antigo pelo novo."
	if DirAccess.rename_absolute(temp, path) != OK:
		if had_old:
			DirAccess.rename_absolute(backup, path)
		DirAccess.remove_absolute(temp)
		return "Não foi possível trocar o save antigo pelo novo."
	if had_old:
		DirAccess.remove_absolute(backup)
	return ""
