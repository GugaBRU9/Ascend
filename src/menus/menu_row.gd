class_name MenuRow
extends Control
## Uma linha de menu: ícone, nome curto e, se houver, o valor ao lado (UX04). A linha
## marcada ganha um fundo claro e uma barra à esquerda; a desligada fica apagada.
##
## A linha cresce quando o nome e o valor não cabem lado a lado (uma confirmação longa
## não fica escrita por cima do nome).
##
## O mouse só marca a linha quando se mexe por cima dela. Um cursor parado não muda a
## marca, nem quando o menu abre embaixo dele: quem usa o teclado não perde o lugar.

signal hovered
signal clicked

const HEIGHT: float = 38.0
const ICON_SIZE: float = 18.0
const PADDING: float = 14.0
const FONT_SIZE: int = 18
const DISABLED_ALPHA: float = 0.35
## Espaço mínimo entre o nome e o valor, em pixels.
const VALUE_GAP: float = 24.0

var _label: Label
var _value: Label
var _icon: StringName = &""
var _selected: bool = false
var _enabled: bool = true
var _min_width: float


func _init(min_width: float = 360.0) -> void:
	_min_width = min_width
	custom_minimum_size = Vector2(min_width, HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_label = _make_label(HORIZONTAL_ALIGNMENT_LEFT)
	_value = _make_label(HORIZONTAL_ALIGNMENT_RIGHT)


## Mostra a opção na linha.
func show_item(item: MenuList.Item, selected: bool) -> void:
	_label.text = item.label
	_value.text = item.value
	_icon = item.icon
	_selected = selected
	_enabled = item.enabled
	modulate.a = 1.0 if item.enabled else DISABLED_ALPHA
	_label.offset_left = PADDING + (ICON_SIZE + 12.0 if _icon != &"" else 0.0)
	custom_minimum_size.x = maxf(_min_width, content_width())
	queue_redraw()


## Largura que o nome e o valor pedem lado a lado, com as margens. O(t) no texto.
func content_width() -> float:
	var width := _label.offset_left + _text_width(_label) + PADDING
	if not _value.text.is_empty():
		width += VALUE_GAP + _text_width(_value)
	return width


func label_text() -> String:
	return _label.text


func _draw() -> void:
	if _selected:
		draw_rect(Rect2(Vector2.ZERO, size), Palette.MENU_SELECTED)
		draw_rect(Rect2(0.0, 0.0, 3.0, size.y), Palette.MENU_ACCENT)
	if _icon != &"":
		var icon_rect := Rect2(
			Vector2(PADDING, (size.y - ICON_SIZE) * 0.5), Vector2(ICON_SIZE, ICON_SIZE)
		)
		MenuIcons.draw(self, _icon, icon_rect, Palette.TEXT)


func _gui_input(event: InputEvent) -> void:
	if not _enabled:
		return
	var motion := event as InputEventMouseMotion
	if motion != null:
		# A engine repete a posição do cursor quando a tela muda; só conta o movimento.
		if not motion.relative.is_zero_approx():
			hovered.emit()
		return
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit()
		accept_event()


func _text_width(label: Label) -> float:
	var font := label.get_theme_font(&"font")
	return font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x


func _make_label(alignment: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.offset_left = PADDING
	label.offset_right = -PADDING
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_color_override("font_color", Palette.TEXT)
	add_child(label)
	return label
