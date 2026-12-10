class_name ItemActions
extends RefCounted
## As ações da aba Mochila sobre um item (UI03): usar em alguém do grupo, comer um prato
## pronto, desmontar em fragmento (CR01), passar para outra mochila, pôr num atalho de
## item rápido e largar.
##
## Regra pura: monta a lista de ações do item marcado, com as que não valem apagadas e o
## motivo ao lado, e executa a escolhida. O protagonista é a pessoa 0 do grupo.

## Pedido de pôr no chão o que foi largado, ao lado de quem carregava (SB07).
signal dropped(item: ItemData, count: int, water: int, owner: Survivor)

const USE_PREFIX: String = "usar_"
const PASS_PREFIX: String = "passar_"
const QUICK: StringName = &"atalho"
const EAT: StringName = &"comer"
const DISMANTLE: StringName = &"desmontar"
## Marca da história de quem já comeu algo que preparou.
const ATE_FLAG: StringName = &"comeu"
const DROP: StringName = &"largar"
const NO_QUICK: String = "nenhum"
const FULL: String = "mochila cheia"

var group: Array[Survivor] = []
## Os atalhos do protagonista. Sem eles, a ação de atalho não aparece.
var quick_slots: QuickSlots
## Falso quando não há onde pôr um item largado: a ação aparece apagada.
var can_drop: bool = true
## Onde fica marcado que o protagonista comeu. Sem ela, comer só gasta o prato.
var story: StoryState
## O sorteio do gatilho do fragmento que sai ao desmontar.
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


## Monta em `list` as ações do item no espaço `slot` da mochila de `owner`. O(g), com g
## pessoas no grupo.
func fill(list: MenuList, owner: int, slot: int) -> void:
	list.clear()
	var stack := _stack(owner, slot)
	if stack == null:
		return
	var item := stack.item
	var usable := _is_usable(item)
	if item.edible:
		list.add(EAT, "Comer")
	if not item.dismantles_into.is_empty():
		list.add(DISMANTLE, "Desmontar")
		list.set_value(DISMANTLE, "vira fragmento")
	for index: int in group.size() if usable else 0:
		var plan := ItemUse.plan(item, group[index], group)
		var id := StringName(USE_PREFIX + str(index))
		list.add(id, "Usar em %s" % _name(index), &"", plan.effect != ItemUse.Effect.NONE)
		list.set_value(id, ItemUse.preview(plan))
	for index: int in group.size():
		if index == owner:
			continue
		var fits := group[index].backpack.space_for(item) > 0
		var id := StringName(PASS_PREFIX + str(index))
		list.add(id, "Passar para %s" % _name(index), &"", fits)
		list.set_value(id, "" if fits else FULL)
	if usable and owner == 0 and quick_slots != null:
		list.add(QUICK, "Atalho rápido")
		list.set_value(QUICK, _quick_text(item.id))
	list.add(DROP, "Largar", &"", can_drop)


## Executa a ação `id` sobre o item no espaço `slot` da mochila de `owner`. `step` diz
## para que lado o atalho rápido anda. Devolve uma frase curta com o que aconteceu, ou
## vazio.
func run(id: StringName, owner: int, slot: int, step: int = 1) -> String:
	var stack := _stack(owner, slot)
	if stack == null:
		return ""
	match id:
		DROP:
			return _drop(stack, owner, slot)
		EAT:
			return _eat(stack, owner, slot)
		DISMANTLE:
			return _dismantle(stack, owner, slot)
		QUICK:
			if quick_slots != null and owner == 0:
				quick_slots.cycle(stack.item.id, step)
			return ""
	return _use_or_pass(stack, id, owner, slot)


# Usar o item em alguém ("usar_2") ou passá-lo para outra mochila ("passar_1").
func _use_or_pass(stack: ItemStack, id: StringName, owner: int, slot: int) -> String:
	var backpack := group[owner].backpack
	var target := _index_after(String(id), USE_PREFIX)
	if target >= 0:
		var result := ItemUse.apply(stack.item, backpack, group[target], group)
		return ItemUse.summary(result, group[target])
	target = _index_after(String(id), PASS_PREFIX)
	if target >= 0 and target != owner and backpack.give(slot, group[target].backpack) > 0:
		return "%s com %s" % [stack.item.display_name, _name(target)]
	return ""


# Larga a pilha inteira: ela sai da mochila e o pedido de pôr no chão é avisado.
func _drop(stack: ItemStack, owner: int, slot: int) -> String:
	if not can_drop:
		return ""
	var item := stack.item
	var count := stack.count
	var water := stack.water_left if item.tracks_water() else -1
	group[owner].backpack.remove_at(slot, count)
	dropped.emit(item, count, water, group[owner])
	return "%s no chão" % item.display_name


# Comer devolve um pouco de vida ao protagonista, aos poucos (meal_heal), gasta uma
# unidade e marca a história. Quem come é o protagonista, de qualquer mochila do grupo.
func _eat(stack: ItemStack, owner: int, slot: int) -> String:
	if not stack.item.edible:
		return ""
	var food := stack.item
	if group[owner].backpack.remove_at(slot, 1) <= 0:
		return ""
	if story != null:
		story.set_flag(ATE_FLAG)
	var healed := 0.0
	if not group.is_empty() and group[0].health != null:
		healed = group[0].health.heal_slowly(food.meal_heal)
	if healed >= 1.0:
		return "Comi: %s (+%d de vida, aos poucos)" % [food.display_name.to_lower(), roundi(healed)]
	return "Comi: %s" % food.display_name.to_lower()


# Desmontar gasta uma unidade e põe o fragmento na mesma mochila. Sem espaço para ele, o
# item volta e nada muda.
func _dismantle(stack: ItemStack, owner: int, slot: int) -> String:
	var item := stack.item
	var fragment := FragmentDrop.from_dismantle(item, rng)
	if fragment == null:
		return ""
	var backpack := group[owner].backpack
	backpack.remove_at(slot, 1)
	if backpack.add(fragment.item()) == 0:
		backpack.add(item)
		return "Não cabe o fragmento na mochila."
	return "%s → %s" % [item.display_name, fragment.display_name()]


func _stack(owner: int, slot: int) -> ItemStack:
	if owner < 0 or owner >= group.size():
		return null
	return group[owner].backpack.stack_at(slot)


# Só remédios e itens de cura são usados em alguém; água e comida são gastas no descanso.
func _is_usable(item: ItemData) -> bool:
	return item.heal_amount > 0.0 or item.category == ItemData.Category.MEDICINE


func _name(index: int) -> String:
	var display_name := group[index].display_name
	return display_name.to_lower() if index == 0 else display_name


func _quick_text(item_id: StringName) -> String:
	var slot := quick_slots.slot_of(item_id)
	return NO_QUICK if slot == QuickSlots.NONE else str(slot + 1)


# O número da pessoa no fim de um `id` como "usar_2", ou -1 se o `id` não é desse tipo
# ou a pessoa não existe.
func _index_after(text: String, prefix: String) -> int:
	if not text.begins_with(prefix):
		return -1
	var number := text.substr(prefix.length())
	if not number.is_valid_int():
		return -1
	var index := number.to_int()
	return index if index >= 0 and index < group.size() else -1
