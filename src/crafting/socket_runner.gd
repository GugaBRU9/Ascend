class_name SocketRunner
extends RefCounted
## Encaixar e tirar fragmentos de um núcleo usando as mochilas do grupo (CR01 a CR05).
##
## Regra pura. O fragmento encaixado sai de uma mochila (a do protagonista primeiro); o
## que sai do núcleo, já com um poder a menos (CR04), volta para a primeira mochila com
## espaço. Combinações e ressonâncias montadas pela primeira vez entram no catálogo de
## descobertas (CR05).

const NO_FRAGMENT: String = "Ninguém do grupo tem esse fragmento."
const NO_SPACE: String = "Não cabe nas mochilas."
const BROKE: String = "%s se desfez."
const RETURNED: String = "%s voltou para a mochila."
const RESONANCE_ID: String = "ressonancia_"
const COMBO_ID: String = "engaste_"


## Os fragmentos diferentes que o grupo carrega, na ordem das mochilas. O(g·n).
static func available(group: Array[Survivor]) -> Array[Fragment]:
	var found: Array[Fragment] = []
	var seen := {}
	for survivor: Survivor in group:
		for slot: int in Backpack.SLOTS:
			var stack := survivor.backpack.stack_at(slot)
			if stack == null or stack.item.category != ItemData.Category.FRAGMENT:
				continue
			if seen.has(stack.item.id):
				continue
			var fragment := Fragment.from_item_id(stack.item.id)
			if fragment != null:
				seen[stack.item.id] = true
				found.append(fragment)
	return found


static func count_in(group: Array[Survivor], fragment: Fragment) -> int:
	var total := 0
	for survivor: Survivor in group:
		total += survivor.backpack.count_of(fragment.item_id())
	return total


## Encaixa `fragment` no encaixe `slot`, tirando-o de uma mochila. Devolve o motivo se não
## deu, ou vazio. Os textos das descobertas novas vão para `discovered`.
static func insert(
	core: FragmentCore,
	slot: int,
	fragment: Fragment,
	group: Array[Survivor],
	state: StoryState,
	discovered: PackedStringArray = PackedStringArray()
) -> String:
	var problem := core.check_insert(slot, fragment)
	if not problem.is_empty():
		return problem
	var taken := false
	for survivor: Survivor in group:
		if survivor.backpack.remove_item(fragment.item_id(), 1) == 1:
			taken = true
			break
	if not taken:
		return NO_FRAGMENT
	core.insert(slot, fragment)
	_record(core, state, discovered)
	return ""


## Diz o que acontece ao tirar o fragmento do encaixe, sem tirar: "volta como ..." ou
## "se desfaz". Vazio se o encaixe está vazio.
static func removal_preview(core: FragmentCore, slot: int) -> String:
	var fragment := core.fragment_at(slot)
	if fragment == null:
		return ""
	var left := fragment.weakened()
	return "volta como %s" % left.display_name() if left != null else "se desfaz"


## Tira o fragmento do encaixe, pagando um poder (CR04). Devolve a frase do que aconteceu.
## Sem espaço nas mochilas para o que volta, nada muda.
static func remove(core: FragmentCore, slot: int, group: Array[Survivor]) -> String:
	var fragment := core.fragment_at(slot)
	if fragment == null:
		return ""
	var left := fragment.weakened()
	if left != null and not _has_space(group, left.item()):
		return NO_SPACE
	core.remove(slot)
	if left == null:
		return BROKE % fragment.display_name()
	for survivor: Survivor in group:
		if survivor.backpack.add(left.item()) == 1:
			break
	return RETURNED % left.display_name()


static func _has_space(group: Array[Survivor], item: ItemData) -> bool:
	for survivor: Survivor in group:
		if survivor.backpack.space_for(item) > 0:
			return true
	return false


# Combinações e ressonância do núcleo como está agora entram no catálogo, uma vez cada.
static func _record(core: FragmentCore, state: StoryState, discovered: PackedStringArray) -> void:
	if state == null:
		return
	for combo: int in core.combos():
		var text := FragmentCombo.catalog_text(combo)
		if state.discover(StringName(COMBO_ID + FragmentCombo.IDS[combo]), text):
			discovered.append(FragmentCombo.display_name(combo))
	var resonance := core.resonance()
	if resonance != EvolutionType.NONE:
		var type_name := EvolutionType.display_name(resonance)
		var text := "Engaste: todos os encaixes com %s → ressonância" % type_name
		if state.discover(StringName(RESONANCE_ID + EvolutionType.id_of(resonance)), text):
			discovered.append("Ressonância de %s" % type_name)
