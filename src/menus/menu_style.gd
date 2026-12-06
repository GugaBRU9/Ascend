class_name MenuStyle
extends RefCounted
## Aparência comum dos menus: o fundo escurecido, o painel e os textos.

const TITLE_SIZE: int = 26
const TEXT_SIZE: int = 16
const HINT_SIZE: int = 13
const PANEL_PADDING: float = 22.0


## Fundo que escurece o jogo atrás do menu e segura os cliques.
static func backdrop() -> ColorRect:
	var rect := ColorRect.new()
	rect.color = Palette.MENU_BACKDROP
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_STOP
	return rect


## Painel do menu, no meio da tela. Devolve a coluna onde o conteúdo entra.
static func centered_panel(parent: Node) -> VBoxContainer:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(center)
	var background := StyleBoxFlat.new()
	background.bg_color = Palette.MENU_PANEL
	background.border_color = Palette.HUD_DIM
	background.set_border_width_all(1)
	background.set_content_margin_all(PANEL_PADDING)
	background.set_corner_radius_all(6)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", background)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)
	return column


static func title(text: String) -> Label:
	return label(text, TITLE_SIZE, Palette.TEXT)


static func hint(text: String = "") -> Label:
	return label(text, HINT_SIZE, Palette.HUD_DIM)


static func label(text: String, font_size: int = TEXT_SIZE, color: Color = Palette.TEXT) -> Label:
	var result := Label.new()
	result.text = text
	result.add_theme_font_size_override("font_size", font_size)
	result.add_theme_color_override("font_color", color)
	return result
