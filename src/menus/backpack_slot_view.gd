class_name BackpackSlotView
extends Control
## Um espaço da mochila na aba Mochila: o ícone do item e a quantidade. O espaço marcado
## ganha o contorno de destaque; o vazio fica só com o contorno apagado.
##
## Como nas linhas de menu, o mouse só marca o espaço quando se mexe por cima dele.

signal hovered
signal clicked

const SIZE: float = 46.0
const ICON_INSET: float = 9.0
const COUNT_FONT_SIZE: int = 12
const SELECTED_WIDTH: float = 2.0

var _stack: ItemStack
var _selected: bool = false
# Resumo do que está desenhado, para só redesenhar quando algo muda.
var _signature: int = -1


func _init() -> void:
	custom_minimum_size = Vector2(SIZE, SIZE)
	mouse_filter = Control.MOUSE_FILTER_STOP


## Mostra o que há no espaço (`null`: vazio) e se ele está marcado. O(1).
func show_stack(stack: ItemStack, selected: bool) -> void:
	var signature := int(selected)
	if stack != null:
		signature += 2 + (hash(stack.item.id) % 9973) * 4 + stack.count * 80000
		signature += stack.water_left * 1000000
	_stack = stack
	_selected = selected
	if signature != _signature:
		_signature = signature
		queue_redraw()


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	draw_rect(box, Palette.MENU_SELECTED if _selected else Palette.HUD_BACK)
	if _selected:
		draw_rect(box, Palette.MENU_ACCENT, false, SELECTED_WIDTH)
	else:
		draw_rect(box, Palette.HUD_DIM, false, 1.0)
	if _stack == null:
		return
	ItemIcons.draw(self, _stack.item, box.grow(-ICON_INSET))
	var amount := ""
	if _stack.item.tracks_water():
		amount = "%d/%d" % [_stack.water_left, _stack.item.water_portions]
	elif _stack.count > 1:
		amount = str(_stack.count)
	if amount.is_empty():
		return
	draw_string(
		ThemeDB.fallback_font,
		Vector2(0.0, size.y - 3.0),
		amount,
		HORIZONTAL_ALIGNMENT_RIGHT,
		size.x - 3.0,
		COUNT_FONT_SIZE,
		Palette.TEXT
	)


func _gui_input(event: InputEvent) -> void:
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
