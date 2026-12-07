class_name SpeechBubble
extends Node2D
## Balão curto sobre um personagem, sem pausar o jogo (RF14.2 e CP03): o protagonista
## comenta um objeto, um companheiro comenta o que o jogador encontrou.
##
## É filho de quem fala e some sozinho. `say_on` cria o balão na primeira fala. Dois
## balões que se encostariam não ficam um em cima do outro: o mais novo sobe acima do mais
## antigo, e o aviso de interação sobe acima dos balões (`InteractionPrompt`).

const DEFAULT_TIME: float = 3.0
const FONT_SIZE: int = 13
const MAX_WIDTH_PX: float = 220.0
## Altura do balão acima do centro de quem fala, em metros.
const HEIGHT_M: float = 0.9
## Grupo de todos os balões, para um saber onde os outros estão.
const GROUP: StringName = &"speech_bubbles"
## Espaço entre dois balões empilhados, em pixels.
const STACK_GAP_PX: float = 4.0
## Quantos balões um balão pode pular para cima, no máximo.
const MAX_STACK: int = 4

# Ordem das falas: quem falou depois sobe acima de quem falou antes.
static var _next_order: int = 0

var _panel: PanelContainer
var _label: Label
var _time_left: float = 0.0
var _order: int = 0


func _init() -> void:
	z_index = 50
	add_to_group(GROUP)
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
	# Uma fala curta ganha um balão do tamanho dela; uma longa quebra em MAX_WIDTH_PX.
	var font := _label.get_theme_font(&"font")
	var width := font.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	_label.custom_minimum_size.x = minf(ceilf(width) + 2.0, MAX_WIDTH_PX)
	_time_left = maxf(seconds, 0.1)
	_order = _next_order
	_next_order += 1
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


## Onde o balão está, em coordenadas do mundo (pixels). Vazio se ele não está na tela.
func world_rect() -> Rect2:
	if not is_visible_in_tree():
		return Rect2()
	return Rect2(_panel.global_position, _panel.size)


## O retângulo do primeiro balão na tela que encosta em `rect` (coordenadas do mundo), ou
## vazio se nenhum encosta. O(b) nos balões, que são poucos: o grupo e as falas do roteiro.
static func overlapping_rect(tree: SceneTree, rect: Rect2) -> Rect2:
	for node: Node in tree.get_nodes_in_group(GROUP):
		var bubble := node as SpeechBubble
		if bubble == null:
			continue
		var theirs := bubble.world_rect()
		if theirs.has_area() and theirs.intersects(rect):
			return theirs
	return Rect2()


## Só roda enquanto o balão está na tela. O(1).
func _process(delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0:
		visible = false
		set_process(false)
		return
	_place()


# Centraliza o balão acima de quem fala; o tamanho dele depende do texto. Se ele encosta
# num balão mais antigo, sobe para cima dele. O(MAX_STACK · b) nos balões na tela; os mais
# antigos não olham os mais novos, então a pilha não oscila de um quadro para o outro.
func _place() -> void:
	_panel.position = Vector2(-_panel.size.x * 0.5, -GameConfig.to_px(HEIGHT_M) - _panel.size.y)
	if not is_inside_tree():
		return
	var others: Array[Node] = get_tree().get_nodes_in_group(GROUP)
	for _step: int in MAX_STACK:
		var mine := Rect2(_panel.global_position, _panel.size).grow(STACK_GAP_PX * 0.5)
		var below := _older_overlapping(others, mine)
		if below == null:
			return
		var theirs := below.world_rect()
		_panel.global_position.y = theirs.position.y - _panel.size.y - STACK_GAP_PX


func _older_overlapping(others: Array[Node], mine: Rect2) -> SpeechBubble:
	for node: Node in others:
		var other := node as SpeechBubble
		if other == null or other == self or other._order > _order:
			continue
		if other.world_rect().intersects(mine):
			return other
	return null
