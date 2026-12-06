class_name SpeechBubble
extends Node2D
## Balão curto sobre um personagem, sem pausar o jogo (RF14.2 e CP03): o protagonista
## comenta um objeto, um companheiro comenta o que o jogador encontrou.
##
## É filho de quem fala e some sozinho. `say_on` cria o balão na primeira fala.

const DEFAULT_TIME: float = 3.0
const FONT_SIZE: int = 13
const MAX_WIDTH_PX: float = 220.0
## Altura do balão acima do centro de quem fala, em metros.
const HEIGHT_M: float = 0.9

var _panel: PanelContainer
var _label: Label
var _time_left: float = 0.0


func _init() -> void:
	z_index = 50
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", FONT_SIZE)
	_label.add_theme_color_override("font_color", Palette.TEXT)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.custom_minimum_size = Vector2(MAX_WIDTH_PX, 0.0)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var background := StyleBoxFlat.new()
	background.bg_color = Palette.PANEL_BACKGROUND
	background.set_content_margin_all(6.0)
	background.set_corner_radius_all(6)
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_theme_stylebox_override("panel", background)
	_panel.add_child(_label)
	add_child(_panel)
	visible = false
	set_process(false)


## Faz `speaker` dizer `message` num balão por `seconds` segundos. Reaproveita o balão que ele
## já tem. Devolve o balão.
static func say_on(speaker: Node2D, message: String, seconds: float = DEFAULT_TIME) -> SpeechBubble:
	var bubble: SpeechBubble = null
	for child: Node in speaker.get_children():
		if child is SpeechBubble:
			bubble = child as SpeechBubble
			break
	if bubble == null:
		bubble = SpeechBubble.new()
		speaker.add_child(bubble)
	bubble.say(message, seconds)
	return bubble


## Mostra `message` por `seconds` segundos. Uma fala nova troca a que estava na tela.
func say(message: String, seconds: float = DEFAULT_TIME) -> void:
	_label.text = message
	_time_left = maxf(seconds, 0.1)
	visible = true
	set_process(true)
	_panel.reset_size()
	_place()


## Tira o balão da tela antes do tempo, por exemplo para dar a vez a outra fala.
func dismiss() -> void:
	visible = false
	set_process(false)


func is_showing() -> bool:
	return visible


func text() -> String:
	return _label.text if visible else ""


## Só roda enquanto o balão está na tela. O(1).
func _process(delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0:
		visible = false
		set_process(false)
		return
	_place()


# Centraliza o balão acima de quem fala; o tamanho dele depende do texto.
func _place() -> void:
	_panel.position = Vector2(-_panel.size.x * 0.5, -GameConfig.to_px(HEIGHT_M) - _panel.size.y)
