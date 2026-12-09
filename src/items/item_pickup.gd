class_name ItemPickup
extends Node2D
## Um item no chão (SB07): chegar perto mostra o aviso de Interagir, e interagir o leva
## para as mochilas do grupo. Criado e recolhido pelo `ItemField`, que escuta
## `collect_requested` (um sinal, e não uma referência ao campo, para os dois scripts não se
## prenderem um ao outro).

## Alguém interagiu com o item: quem criou o nó decide o que vai para as mochilas.
signal collect_requested(pickup: ItemPickup, by: Player)

const ICON_SIZE: float = 20.0
const COUNT_FONT_SIZE: int = 11
const REACH_M: float = 1.2

var item: ItemData
var count: int = 1
## Água de um recipiente que não está cheio (-1: cheio).
var water_left: int = -1

var _interactable: Interactable = Interactable.new()


func _init() -> void:
	_interactable.reach_m = REACH_M
	_interactable.interacted.connect(_on_interacted)
	add_child(_interactable)


## Define o que está no chão. Chamado pelo `ItemField` antes de entrar em cena.
func setup(pickup_item: ItemData, pickup_count: int, water: int = -1) -> void:
	item = pickup_item
	count = maxi(pickup_count, 1)
	water_left = water
	# O fragmento é o pó endurecido que a mancha sente: ele é extraído, não pego.
	# O nome do fragmento ("Força I (passivo)") fica como está: o número romano não diminui.
	if item.category == ItemData.Category.FRAGMENT:
		_interactable.prompt = "Extrair %s" % item.display_name
	else:
		_interactable.prompt = "Pegar %s" % item.display_name.to_lower()
	queue_redraw()


## O texto do botão: "Pegar …" ou, num fragmento, "Extrair …".
func prompt() -> String:
	return _interactable.prompt


## Atualiza quantas unidades sobraram no chão depois de uma coleta parcial.
func set_count(new_count: int) -> void:
	count = new_count
	queue_redraw()


func _draw() -> void:
	if item == null:
		return
	var rect := Rect2(Vector2(-ICON_SIZE, -ICON_SIZE) * 0.5, Vector2(ICON_SIZE, ICON_SIZE))
	ItemIcons.draw(self, item, rect)
	if count > 1:
		draw_string(
			ThemeDB.fallback_font,
			Vector2(ICON_SIZE * 0.5 + 2.0, ICON_SIZE * 0.5),
			"x%d" % count,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1.0,
			COUNT_FONT_SIZE,
			Palette.TEXT
		)


func _on_interacted(by: Player) -> void:
	collect_requested.emit(self, by)
