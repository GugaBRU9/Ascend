class_name HudQuickItems
extends Control
## Os 4 atalhos de item rápido no HUD (UI01), no canto inferior direito, acima da arma:
## o botão do atalho, o ícone do item e quantos há na mochila do protagonista.
##
## Um atalho vazio fica só com o contorno; um item que acabou fica apagado, com zero.

const SLOT_SIZE: float = 36.0
const GAP: float = 6.0
const ICON_INSET: float = 7.0
const KEY_FONT_SIZE: int = 11
const COUNT_FONT_SIZE: int = 12
const EMPTY_ALPHA: float = 0.35
const ARROW_SIZE: float = 4.0
## Para onde aponta a seta de cada atalho no controle: o direcional (UI09).
const DPAD: Array[Vector2] = [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]

var player: Player

# Resumo numérico do que está desenhado, para só redesenhar quando algo muda.
var _signature: int = -1


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(
		QuickSlots.COUNT * SLOT_SIZE + (QuickSlots.COUNT - 1) * GAP, SLOT_SIZE
	)
	visible = false


## O que cada atalho mostra, para os testes: "1 Curativo x2", ou "1 vazio".
func labels() -> PackedStringArray:
	var result := PackedStringArray()
	if not is_instance_valid(player):
		return result
	for slot: int in QuickSlots.COUNT:
		var item := ItemCatalog.find(player.quick_slots.id_at(slot))
		if item == null:
			result.append("%d vazio" % (slot + 1))
		else:
			var count := player.survivor.backpack.count_of(item.id)
			result.append("%d %s x%d" % [slot + 1, item.display_name, count])
	return result


## Confere se algo mudou e só então redesenha. O(1): 4 atalhos e uma mochila de 12.
func refresh() -> void:
	if not is_instance_valid(player):
		return
	var signature := int(InputDevice.is_gamepad())
	for slot: int in QuickSlots.COUNT:
		var id := player.quick_slots.id_at(slot)
		signature = signature * 31 + hash(id) % 9973
		signature = signature * 31 + player.survivor.backpack.count_of(id)
	if signature == _signature:
		return
	_signature = signature
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(player):
		return
	var gamepad := InputDevice.is_gamepad()
	var font := ThemeDB.fallback_font
	for slot: int in QuickSlots.COUNT:
		var origin := Vector2(slot * (SLOT_SIZE + GAP), 0.0)
		var box := Rect2(origin, Vector2(SLOT_SIZE, SLOT_SIZE))
		draw_rect(box, Palette.HUD_BACK)
		draw_rect(box, Palette.HUD_DIM, false, 1.0)
		_draw_button(slot, origin, gamepad)
		var item := ItemCatalog.find(player.quick_slots.id_at(slot))
		if item == null:
			continue
		var count := player.survivor.backpack.count_of(item.id)
		var icon := box.grow(-ICON_INSET)
		if count <= 0:
			draw_rect(icon, Color(Palette.TEXT, EMPTY_ALPHA), false, 1.0)
		else:
			ItemIcons.draw(self, item, icon)
		draw_string(
			font,
			origin + Vector2(0.0, SLOT_SIZE - 3.0),
			str(count),
			HORIZONTAL_ALIGNMENT_RIGHT,
			SLOT_SIZE - 3.0,
			COUNT_FONT_SIZE,
			Palette.TEXT
		)


# O botão do atalho no canto do quadro: o número, no teclado, ou a direção, no controle.
func _draw_button(slot: int, origin: Vector2, gamepad: bool) -> void:
	if not gamepad:
		draw_string(
			ThemeDB.fallback_font,
			origin + Vector2(3.0, KEY_FONT_SIZE),
			str(slot + 1),
			HORIZONTAL_ALIGNMENT_LEFT,
			-1.0,
			KEY_FONT_SIZE,
			Palette.TEXT
		)
		return
	var center := origin + Vector2(ARROW_SIZE + 3.0, ARROW_SIZE + 3.0)
	var forward := DPAD[slot] * ARROW_SIZE
	var side := forward.orthogonal()
	draw_colored_polygon(
		PackedVector2Array([center + forward, center - forward + side, center - forward - side]),
		Palette.TEXT
	)
