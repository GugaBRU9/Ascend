class_name HudNotices
extends VBoxContainer
## Avisos do HUD (UI01), no canto superior direito: no máximo 3 ao mesmo tempo, cada um
## por 3 s. A fila é do `NoticeQueue`; aqui só se mostra.

const FONT_SIZE: int = 15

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
		var label := Label.new()
		label.text = line
		label.add_theme_font_size_override("font_size", FONT_SIZE)
		label.add_theme_color_override("font_color", Palette.TEXT)
		panel.add_child(label)
		add_child(panel)
