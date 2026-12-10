class_name HudNotices
extends VBoxContainer
## Avisos do HUD (UI01), no canto superior direito: no máximo 3 ao mesmo tempo, cada um
## por 3 s. A fila é do `NoticeQueue`; aqui só se mostra. Um aviso curto ganha um fundo do
## tamanho dele; um longo quebra em `MAX_WIDTH_PX`, sem ser cortado.

const FONT_SIZE: int = 15
const MAX_WIDTH_PX: float = 420.0

var _queue: NoticeQueue = NoticeQueue.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 6)


func post(text: String) -> void:
	if _queue.push(text):
		_rebuild()


## Os avisos na tela agora, do mais antigo para o mais novo.
func shown_texts() -> PackedStringArray:
	return _queue.shown()


## O(1) na maior parte dos quadros; refaz as linhas (no máximo 3) quando a fila muda.
func tick(delta: float) -> void:
	if _queue.tick(delta):
		_rebuild()


func _rebuild() -> void:
	for child: Node in get_children():
		child.queue_free()
	for line: String in _queue.shown():
		var background := StyleBoxFlat.new()
		background.bg_color = Palette.HUD_BACK
		background.set_content_margin_all(8.0)
		background.set_corner_radius_all(4)
		var panel := PanelContainer.new()
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.size_flags_horizontal = Control.SIZE_SHRINK_END
		panel.add_theme_stylebox_override("panel", background)
		add_child(panel)
		var label := Label.new()
		label.text = line
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override("font_size", FONT_SIZE)
		label.add_theme_color_override("font_color", Palette.TEXT)
		panel.add_child(label)
		label.custom_minimum_size.x = line_width(label, line)


## A largura da linha de um aviso: a do texto, até `MAX_WIDTH_PX`. O(n) no texto.
static func line_width(label: Label, line: String) -> float:
	var font := label.get_theme_font(&"font")
	var width := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	return minf(ceilf(width) + 2.0, MAX_WIDTH_PX)
