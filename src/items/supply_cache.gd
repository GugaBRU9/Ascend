class_name SupplyCache
extends Interactable
## Um lugar do cenário que guarda itens: a geladeira, o armário. Interagir põe os itens
## nas mochilas do grupo e o protagonista comenta o que achou num balão (RF14.2). O que
## não couber fica no chão.

## Os itens, pelo `id`, e quantos de cada, na mesma ordem.
@export var item_ids: PackedStringArray = PackedStringArray()
@export var counts: PackedInt32Array = PackedInt32Array()
## O que o protagonista diz ao abrir.
@export_multiline var comment: String = ""
## O que ele diz quando não sobrou nada.
@export_multiline var empty_comment: String = "Não tem mais nada aqui."
## Quantas vezes dá para pegar. Negativo: sem limite (a sala de testes).
@export var uses: int = 1
## Marco da história gravado quando o lugar esvazia, para ele continuar vazio depois de
## carregar um save ou de voltar ao lugar. Vazio: não grava.
@export var emptied_flag: StringName = &""
## Ligado, os recipientes de água saem vazios (as panelas e o balde da cena 8, para encher
## na torneira); desligado, saem cheios.
@export var empty_containers: bool = false

## Para onde vão os itens: as mochilas do grupo de quem interagiu.
var item_field: ItemField


func _init() -> void:
	super()
	interacted.connect(_on_interacted)


## Diz se não sobrou nada. Lido na hora, e não ao entrar na cena: o save do lugar só
## restaura a história depois de as peças estarem prontas.
func is_empty() -> bool:
	if emptied_flag != &"" and Story.state.has_flag(emptied_flag):
		uses = 0
	return uses == 0


func _on_interacted(by: Player) -> void:
	if is_empty():
		SpeechBubble.say_on(by, empty_comment)
		return
	if not is_instance_valid(item_field):
		GameLog.error("itens", "%s: sem ItemField, os itens não saem." % name)
		return
	if uses > 0:
		uses -= 1
		if uses == 0 and emptied_flag != &"":
			Story.state.set_flag(emptied_flag)
	if not comment.is_empty():
		SpeechBubble.say_on(by, comment)
	for index: int in mini(item_ids.size(), counts.size()):
		var item := ItemCatalog.find(StringName(item_ids[index]))
		if item == null:
			GameLog.error("itens", "%s: item desconhecido '%s'." % [name, item_ids[index]])
			continue
		var water := 0 if empty_containers and item.tracks_water() else -1
		var left := counts[index] - item_field.give(item, counts[index], by, water)
		# O que não coube fica no chão, ao lado de quem abriu (SB07).
		if left > 0:
			item_field.drop(item, left, by.position_m(), water)
