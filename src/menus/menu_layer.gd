class_name MenuLayer
extends CanvasLayer
## Base dos menus que abrem por cima do jogo (UI04 e UI06): pausa o jogo ao abrir e o
## devolve ao fechar.
##
## Dois cuidados com os botões: o menu só começa a ler depois que o botão que o abriu foi
## solto, e o jogo só volta depois que o botão que o fechou foi solto. Assim um aperto
## nunca vale duas vezes (fechar a pausa com A não vira uma esquiva).

signal opened
signal closed

var _armed: bool = false
var _closing: bool = false


func _init() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	set_process(false)


func _ready() -> void:
	InputDevice.device_changed.connect(_on_device_changed)
	# A engine liga o `_process` sozinha ao aprontar quem o define, por cima do
	# `set_process(false)` de `_init`. Fechado, o menu não pode ler os botões: andar para
	# baixo e esquivar mexeria num menu que ninguém vê.
	set_process(visible or _closing)


# Sair de cena com o menu aberto não deixa o jogo pausado.
func _exit_tree() -> void:
	visible = false
	_closing = false
	set_process(false)
	GamePause.release(self)


## Abre o menu e pausa o jogo. Devolve falso se ele já está aberto ou ainda fechando.
func open_menu() -> bool:
	if visible or _closing or not is_inside_tree():
		return false
	visible = true
	_armed = false
	GamePause.hold(self)
	set_process(true)
	_on_opened()
	_refresh_hint()
	opened.emit()
	return true


## Fecha o menu. O jogo volta assim que os botões forem soltos.
func close_menu() -> void:
	if not visible:
		return
	visible = false
	_closing = true


func is_open() -> bool:
	return visible


## Diz se o menu está aberto e já lendo os botões.
func is_armed() -> bool:
	return visible and _armed


## O(1) por quadro, mais o que o menu aberto fizer com os botões.
func _process(_delta: float) -> void:
	if not visible and not _closing:
		set_process(false)
		return
	if _closing:
		if MenuInput.can_resume():
			_closing = false
			set_process(false)
			GamePause.release(self)
			closed.emit()
		return
	if not _armed:
		_armed = MenuInput.can_arm()
		return
	_read_input()


# Chamado quando o menu abre, antes de aparecer.
func _on_opened() -> void:
	pass


# Chamado a cada quadro com o menu aberto e os botões liberados.
func _read_input() -> void:
	pass


# Atualiza o rodapé com os nomes dos botões do dispositivo em uso (UI08).
func _refresh_hint() -> void:
	pass


func _on_device_changed(_device: int) -> void:
	if visible:
		_refresh_hint()
