class_name MenuRow
extends Control
## Uma linha de menu: ícone, nome curto e, se houver, o valor ao lado (UX04). A linha
## marcada ganha um fundo claro e uma barra à esquerda; a desligada fica apagada.
##
## A linha cresce quando o nome e o valor não cabem lado a lado (uma confirmação longa
## não fica escrita por cima do nome).
##
## Uma opção com botão de lado (a lixeira de um save) ganha um quadrado à frente do nome,
## marcado à parte. As linhas da mesma lista sem botão reservam o espaço, para os nomes
## ficarem alinhados.
##
## O mouse só marca a linha quando se mexe por cima dela. Um cursor parado não muda a
## marca, nem quando o menu abre embaixo dele: quem usa o teclado não perde o lugar.

## `side` diz se o cursor está no botão de lado.
signal hovered(side: bool)
signal clicked(side: bool)

const HEIGHT: float = 38.0
const ICON_SIZE: float = 18.0
const PADDING: float = 14.0
const FONT_SIZE: int = 18
const DISABLED_ALPHA: float = 0.35
## Espaço mínimo entre o nome e o valor, em pixels.
const VALUE_GAP: float = 24.0
## Espaço entre o botão de lado e a linha, em pixels.
const SIDE_GAP: float = 6.0
## Fundo do botão de lado quando a marca não está nele.
const SIDE_IDLE_ALPHA: float = 0.4

var _label: Label
var _value: Label
var _icon: StringName = &""
var _selected: bool = false
var _enabled: bool = true
var _side_icon: StringName = &""
var _side_focused: bool = false
var _reserve_side: bool = false
var _min_width: float


func _init(min_width: float = 360.0) -> void:
	_min_width = min_width
	custom_minimum_size = Vector2(min_width, HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_label = _make_label(HORIZONTAL_ALIGNMENT_LEFT)
	_value = _make_label(HORIZONTAL_ALIGNMENT_RIGHT)


## Mostra a opção na linha. `side_focused`: a marca está no botão de lado; `reserve_side`:
## alguma linha da lista tem botão de lado, então esta guarda o lugar dele.
func show_item(
	item: MenuList.Item, selected: bool, side_focused: bool = false, reserve_side: bool = false
) -> void:
	_label.text = item.label
	_value.text = item.value
	_icon = item.icon
	_selected = selected
	_enabled = item.enabled
	_side_icon = item.side_icon
	_side_focused = selected and side_focused and _side_icon != &""
	_reserve_side = reserve_side or _side_icon != &""
	modulate.a = 1.0 if item.enabled else DISABLED_ALPHA
	_label.offset_left = side_width() + PADDING + (ICON_SIZE + 12.0 if _icon != &"" else 0.0)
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


## Largura que fica à frente do nome para o botão de lado (zero sem ele).
func side_width() -> float:
	return HEIGHT + SIDE_GAP if _reserve_side else 0.0


## Diz se a linha mostra um botão de lado.
func has_side() -> bool:
	return _side_icon != &""


func _draw() -> void:
	var lead := side_width()
	if _side_icon != &"":
		_draw_side()
	if _selected and not _side_focused:
		draw_rect(Rect2(lead, 0.0, size.x - lead, size.y), Palette.MENU_SELECTED)
		draw_rect(Rect2(lead, 0.0, 3.0, size.y), Palette.MENU_ACCENT)
	if _icon != &"":
		var icon_rect := Rect2(
			Vector2(lead + PADDING, (size.y - ICON_SIZE) * 0.5), Vector2(ICON_SIZE, ICON_SIZE)
		)
		MenuIcons.draw(self, _icon, icon_rect, Palette.TEXT)


# O quadrado do botão de lado: apagado em espera, claro e com a barra quando marcado.
func _draw_side() -> void:
	var box := Rect2(0.0, 0.0, HEIGHT, size.y)
	var idle := Palette.MENU_SELECTED
	idle.a *= SIDE_IDLE_ALPHA
	draw_rect(box, Palette.MENU_SELECTED if _side_focused else idle)
	if _side_focused:
		draw_rect(Rect2(0.0, 0.0, 3.0, size.y), Palette.MENU_ACCENT)
	var icon_rect := Rect2(
		box.get_center() - Vector2.ONE * ICON_SIZE * 0.5, Vector2.ONE * ICON_SIZE
	)
	MenuIcons.draw(
		self, _side_icon, icon_rect, Palette.MENU_ACCENT if _side_focused else Palette.TEXT
	)


func _gui_input(event: InputEvent) -> void:
	if not _enabled:
		return
	var motion := event as InputEventMouseMotion
	if motion != null:
		# A engine repete a posição do cursor quando a tela muda; só conta o movimento.
		if not motion.relative.is_zero_approx():
			hovered.emit(_is_on_side(motion.position))
		return
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(_is_on_side(click.position))
		accept_event()


func _is_on_side(point: Vector2) -> bool:
	return _side_icon != &"" and point.x < HEIGHT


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
