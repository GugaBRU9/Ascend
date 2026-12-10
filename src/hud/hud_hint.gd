class_name HudHint
extends PanelContainer
## A dica fixa do HUD (UI01 e UI08): uma linha com o botão, embaixo, no meio da tela, que
## fica até o jogador fazer o que ela ensina (agachar, abrir o mapa). Os avisos do canto
## somem em 3 s; esta não. Só uma por vez: uma dica nova troca a anterior.
##
## Só mostra. Quem decide quando ela sai é o lugar (`GameLevel.teach`).

const FONT_SIZE: int = 17
## Distância da borda de baixo da tela, em pixels.
const BOTTOM: float = 96.0

var _label: Label


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var background := StyleBoxFlat.new()
	background.bg_color = Palette.HUD_BACK
	background.border_color = Palette.MENU_ACCENT
	background.set_border_width_all(2)
	background.set_content_margin_all(10.0)
	background.set_corner_radius_all(4)
	add_theme_stylebox_override("panel", background)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", FONT_SIZE)
	_label.add_theme_color_override("font_color", Palette.TEXT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_label)
	visible = false


## Mostra `text` até `clear`. Vazio é o mesmo que `clear`.
func hold(text: String) -> void:
	_label.text = text.strip_edges()
	visible = not _label.text.is_empty()


func clear() -> void:
	_label.text = ""
	visible = false


## O texto na tela, ou vazio.
func text() -> String:
	return _label.text if visible else ""
