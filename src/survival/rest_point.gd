class_name RestPoint
extends Interactable
## Um ponto de descanso (SB11): fogueira, assentamento, a casa do protagonista. Interagir
## abre o menu do ponto de descanso, com Salvar, Descansar, Bancada, Redistribuir pontos e
## Viajar. Quem passa por um pela primeira vez o descobre (SB12).

const PROMPT: String = "Ponto de descanso"
## Onde o grupo aparece ao chegar de viagem ou ao carregar um save feito aqui, em metros:
## abaixo do ponto e do nome dele, para o protagonista não cobrir o nome.
const ARRIVAL_OFFSET_M := Vector2(0.0, 1.6)

## Id estável, gravado nos saves.
@export var point_id: StringName = &""
@export var display_name: String = ""
## Os armazéns do lugar que entram no descanso (a casa: a geladeira, o armário e a água da
## pia e da bacia), pelo `id` em `StoryState.storage`. Vazio: só as mochilas.
@export var pantry_ids: Array[StringName] = []
## O descanso é uma refeição do grupo (o jantar em casa): gasta água e comida mesmo com
## todos de vida cheia. Desligado, quem está de vida cheia só salva (SB08).
@export var shared_meal: bool = false


func _init() -> void:
	super()
	prompt = PROMPT


## O que está guardado nos armazéns do ponto, na ordem de `pantry_ids`. O(p).
func pantry(state: StoryState) -> Array[Backpack]:
	var boxes: Array[Backpack] = []
	if state == null:
		return boxes
	for storage_id: StringName in pantry_ids:
		boxes.append(state.storage(storage_id))
	return boxes


## Onde o grupo fica ao chegar aqui, em metros.
func arrival_m() -> Vector2:
	return global_position / GameConfig.PX_PER_M + ARRIVAL_OFFSET_M
