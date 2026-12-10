class_name FragmentCore
extends RefCounted
## O núcleo de um item equipável (CR01 a CR04): uma fileira de encaixes, cada um com um
## fragmento ou vazio. A raridade do item diz quantos encaixes e quanta energia o núcleo
## tem; fragmentos mais fortes gastam mais energia (CR02).
##
## Encaixes lado a lado são vizinhos: dois tipos que combinam geram um efeito extra.
## Todos os encaixes cheios com o mesmo tipo ativam a ressonância (CR03). Tirar um
## fragmento custa um nível de poder dele; um fragmento de poder 1 se desfaz (CR04).

signal changed

enum Rarity { COMMON, UNCOMMON, RARE, LEGENDARY }

const RARITIES: Array[Rarity] = [Rarity.COMMON, Rarity.UNCOMMON, Rarity.RARE, Rarity.LEGENDARY]
const RARITY_NAMES: Array[String] = ["comum", "incomum", "raro", "lendário"]
const RARITY_IDS: Array[String] = ["comum", "incomum", "raro", "lendario"]
## Encaixes por raridade: de 3 (comum) a 6 (lendário).
const SLOTS: Array[int] = [3, 4, 5, 6]
## Energia por raridade (CR02).
const ENERGY: Array[int] = [5, 7, 9, 12]
## Peso de cada raridade no sorteio de um item novo (RF06.1).
const ROLL_WEIGHTS: Array[int] = [60, 25, 12, 3]
const FULL_ENERGY: String = "Energia insuficiente: precisa de %d, sobra %d."
const OCCUPIED: String = "O encaixe já tem um fragmento."
const NO_SLOT: String = "Esse encaixe não existe."

var rarity: Rarity

var _slots: Array[Fragment] = []


func _init(core_rarity: Rarity = Rarity.COMMON) -> void:
	rarity = core_rarity
	_slots.resize(SLOTS[rarity])


## Sorteia a raridade de um item novo (RF06.1). O(4).
static func roll_rarity(rng: RandomNumberGenerator) -> Rarity:
	var total := 0
	for weight: int in ROLL_WEIGHTS:
		total += weight
	var pick := rng.randi_range(1, total)
	for rarity_index: int in RARITIES.size():
		pick -= ROLL_WEIGHTS[rarity_index]
		if pick <= 0:
			return RARITIES[rarity_index]
	return Rarity.COMMON


func rarity_name() -> String:
	return RARITY_NAMES[rarity]


func slot_count() -> int:
	return _slots.size()


func energy_limit() -> int:
	return ENERGY[rarity]


func energy_used() -> int:
	var total := 0
	for fragment: Fragment in _slots:
		if fragment != null:
			total += fragment.energy_cost()
	return total


func fragment_at(slot: int) -> Fragment:
	return _slots[slot] if slot >= 0 and slot < _slots.size() else null


## Os fragmentos encaixados, sem os vazios, na ordem dos encaixes.
func fragments() -> Array[Fragment]:
	var result: Array[Fragment] = []
	for fragment: Fragment in _slots:
		if fragment != null:
			result.append(fragment)
	return result


## Diz por que `fragment` não pode ir no encaixe `slot`, ou vazio se pode. O(s).
func check_insert(slot: int, fragment: Fragment) -> String:
	if slot < 0 or slot >= _slots.size() or fragment == null:
		return NO_SLOT
	if _slots[slot] != null:
		return OCCUPIED
	var left := energy_limit() - energy_used()
	if fragment.energy_cost() > left:
		return FULL_ENERGY % [fragment.energy_cost(), left]
	return ""


## Encaixa o fragmento. Devolve falso, sem mudar nada, se ele não cabe ali.
func insert(slot: int, fragment: Fragment) -> bool:
	if not check_insert(slot, fragment).is_empty():
		return false
	_slots[slot] = fragment
	changed.emit()
	return true


## Tira o fragmento do encaixe, pagando o custo (CR04): devolve o fragmento com um poder a
## menos, ou `null` se ele se desfez (ou se o encaixe estava vazio).
func remove(slot: int) -> Fragment:
	var fragment := fragment_at(slot)
	if fragment == null:
		return null
	_slots[slot] = null
	changed.emit()
	return fragment.weakened()


## O tipo em ressonância (CR03): todos os encaixes cheios com o mesmo tipo. `NONE` se não
## há ressonância. O(s).
func resonance() -> int:
	var kind := EvolutionType.NONE
	for fragment: Fragment in _slots:
		if fragment == null:
			return EvolutionType.NONE
		if kind == EvolutionType.NONE:
			kind = fragment.type
		elif fragment.type != kind:
			return EvolutionType.NONE
	return kind


## As combinações ativas, uma vez cada, dos pares de encaixes vizinhos. O(s).
func combos() -> Array[int]:
	var result: Array[int] = []
	for slot: int in _slots.size() - 1:
		var left := _slots[slot]
		var right := _slots[slot + 1]
		if left == null or right == null:
			continue
		var combo := FragmentCombo.of(left.type, right.type)
		if combo != FragmentCombo.NONE and not result.has(combo):
			result.append(combo)
	return result


## Uma linha curta do núcleo: "Pé de cabra (comum): 2 de 3 encaixes, energia 3 de 5".
func summary(item_name: String) -> String:
	return (
		"%s (%s): %d de %d encaixes, energia %d de %d"
		% [
			item_name,
			rarity_name(),
			fragments().size(),
			slot_count(),
			energy_used(),
			energy_limit()
		]
	)


## Copia o núcleo para um dicionário de tipos simples, para o salvamento (etapa 9).
func to_dict() -> Dictionary:
	var slots: Array = []
	for fragment: Fragment in _slots:
		slots.append(String(fragment.item_id()) if fragment != null else "")
	return {"rarity": RARITY_IDS[rarity], "slots": slots}


## Monta um núcleo salvo. Entradas inválidas ficam vazias e vão para `problems`; um
## fragmento que passe da energia também fica de fora.
static func from_dict(
	data: Dictionary, problems: PackedStringArray = PackedStringArray()
) -> FragmentCore:
	var rarity_index := RARITY_IDS.find(str(data.get("rarity", "")))
	if rarity_index < 0:
		problems.append("raridade inválida; usando comum")
		rarity_index = 0
	var core := FragmentCore.new(rarity_index as Rarity)
	var slots: Variant = data.get("slots", [])
	if not slots is Array:
		problems.append("'slots' não é uma lista")
		return core
	if (slots as Array).size() > core.slot_count():
		problems.append("encaixes a mais ignorados")
	for slot: int in mini((slots as Array).size(), core.slot_count()):
		var entry: Variant = (slots as Array)[slot]
		if entry is String and (entry as String).is_empty():
			continue
		var fragment := Fragment.from_item_id(StringName(str(entry)))
		if fragment == null or not core.insert(slot, fragment):
			problems.append("fragmento inválido no encaixe %d" % (slot + 1))
	return core
