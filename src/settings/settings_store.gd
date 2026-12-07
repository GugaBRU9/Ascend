extends Node
## Guarda as opções do jogo, aplica na janela e grava em disco.
##
## Autoload `Settings`. O arquivo é JSON, lido com limite de tamanho e conferido campo a
## campo pelo `GameSettings`: nada do arquivo é executado, e um valor fora das listas vira
## o padrão. As opções são gravadas a cada mudança.

signal changed

const DEFAULT_PATH: String = "user://opcoes.json"
const MAX_FILE_BYTES: int = 4096

var current: GameSettings = GameSettings.new()
## Onde as opções são gravadas. Os testes apontam para outro arquivo.
var path: String = DEFAULT_PATH


func _ready() -> void:
	load_from_disk()
	apply()


## Lê as opções do disco. Sem arquivo, ou com arquivo ilegível, valem os padrões.
func load_from_disk() -> void:
	current = GameSettings.new()
	if not FileAccess.file_exists(path):
		return
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		GameLog.warning("opcoes", "Não foi possível abrir as opções; valem os padrões.")
		return
	if file.get_length() > MAX_FILE_BYTES:
		GameLog.warning("opcoes", "Arquivo de opções grande demais; valem os padrões.")
		return
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK or not json.data is Dictionary:
		GameLog.warning("opcoes", "Arquivo de opções ilegível; valem os padrões.")
		return
	var problems := PackedStringArray()
	current = GameSettings.from_dict(json.data as Dictionary, problems)
	if not problems.is_empty():
		GameLog.warning("opcoes", "Opções corrigidas: %s." % "; ".join(problems))


## Grava as opções. Devolve falso, com o motivo no log, se não conseguir.
func save() -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		GameLog.error(
			"opcoes", "Não foi possível gravar as opções (erro %d)." % FileAccess.get_open_error()
		)
		return false
	file.store_string(JSON.stringify(current.to_dict(), "\t"))
	return true


## Aplica as opções na janela e na engine. Sem janela (testes e verificação), não mexe em
## nada: não há janela para mudar, e limitar os quadros só deixaria os testes lentos.
func apply() -> void:
	TranslationServer.set_locale(current.locale)
	if DisplayServer.get_name() == "headless" or _runs_at_fixed_rate():
		return
	Engine.max_fps = current.fps_limit
	var window := get_window()
	var wanted_mode := Window.MODE_FULLSCREEN if current.fullscreen else Window.MODE_WINDOWED
	if window.mode != wanted_mode:
		window.mode = wanted_mode
	if current.fullscreen:
		return
	var size := GameSettings.fit_resolution(current.resolution, usable_screen_size())
	if size != current.resolution:
		GameLog.info(
			"opcoes",
			(
				"A janela de %s não cabe na tela; usando %d x %d."
				% [current.resolution_label(), size.x, size.y]
			)
		)
	if window.size != size:
		window.size = size
		window.move_to_center()


## A área livre da tela onde está a janela; zero sem janela (testes e verificação).
func usable_screen_size() -> Vector2i:
	if DisplayServer.get_name() == "headless":
		return Vector2i.ZERO
	return DisplayServer.screen_get_usable_rect(get_window().current_screen).size


## Aplica, grava e avisa quem mostra as opções. Chamado a cada mudança feita no menu.
func commit() -> void:
	apply()
	save()
	changed.emit()


## Volta aos padrões sem gravar. Usado entre testes.
func restore_defaults() -> void:
	current = GameSettings.new()
	path = DEFAULT_PATH
	apply()


# O roteiro das capturas roda com passo fixo; limitar os quadros ali mudaria o tempo dele.
func _runs_at_fixed_rate() -> bool:
	return OS.get_cmdline_args().has("--fixed-fps")
