class_name SupplyCache
extends Interactable
## Um lugar do cenário que guarda itens: a geladeira, o armário. Interagir põe os itens
## nas mochilas do grupo e o protagonista comenta o que achou numa conversa (RF14.2). O
## que não couber fica no chão.
##
## Com `storage_id`, o lugar é um armazém: os itens iniciais entram nele (uma vez só), e
## interagir pede a tela onde se pega e se guarda (`storage_requested`). O que ele guarda
## fica na história (`StoryState.storage`), então vale em todas as versões do lugar.

## Pedido da tela do armazém. A cena liga isto aos menus.
signal storage_requested(cache: SupplyCache)
## Pedido de conversa com o comentário do protagonista; quem atende é o `GameLevel`.
signal remarked(lines: Array[DialogueLine])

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

## O armazém onde os itens ficam guardados. Vazio: o lugar só dá os itens, sem guardar.
@export var storage_id: StringName = &""
## O nome mostrado na tela do armazém, como "Geladeira".
@export var display_name: String = ""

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


## Diz se o lugar é um armazém (pega e guarda).
func is_storage() -> bool:
	return storage_id != &""


## O que o armazém guarda, ou `null` se o lugar não é um armazém.
func storage() -> Backpack:
	return Story.state.storage(storage_id) if is_storage() else null


## O nome do lugar na tela do armazém.
func title() -> String:
	return display_name if not display_name.is_empty() else String(name)


func _on_interacted(by: Player) -> void:
	if is_storage():
		_open_storage(by)
		return
	if is_empty():
		_remark(empty_comment)
		return
	if not is_instance_valid(item_field):
		GameLog.error("itens", "%s: sem ItemField, os itens não saem." % name)
		return
	_use_once()
	_remark(comment)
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


# Na primeira vez, os itens iniciais entram no armazém e o protagonista comenta; depois,
# só abre a tela.
func _open_storage(_by: Player) -> void:
	if not is_empty():
		_remark(comment)
		var box := storage()
		for index: int in mini(item_ids.size(), counts.size()):
			var item := ItemCatalog.find(StringName(item_ids[index]))
			if item == null:
				GameLog.error("itens", "%s: item desconhecido '%s'." % [name, item_ids[index]])
				continue
			var water := 0 if empty_containers and item.tracks_water() else -1
			if box.add(item, counts[index], water) < counts[index]:
				GameLog.warning("itens", "%s: o armazém lotou no estoque inicial." % name)
		# Depois do estoque: quem acompanha o marco já vê os itens lá dentro.
		_use_once()
	storage_requested.emit(self)


func _remark(text: String) -> void:
	if text.is_empty():
		return
	var lines: Array[DialogueLine] = [DialogueLine.of(Player.SURVIVOR_NAME, text)]
	remarked.emit(lines)


func _use_once() -> void:
	if uses > 0:
		uses -= 1
		if uses == 0 and emptied_flag != &"":
			Story.state.set_flag(emptied_flag)
