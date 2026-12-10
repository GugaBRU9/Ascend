class_name Fragment
extends RefCounted
## Um fragmento do engaste (CR01): um dos 9 tipos de evolução, um gatilho e um poder de 1
## a 3. O tipo diz o efeito, o gatilho diz quando ele age, e o poder diz o tamanho do
## efeito e quanta energia do núcleo ele gasta (CR02).
##
## Na mochila, um fragmento é um item comum, que empilha com os iguais: o `id` do item
## ("frag_fogo_ataque_2") diz tudo o que ele é, e `item()` monta e guarda o `ItemData`.

enum Trigger { PASSIVE, ON_HIT, ON_HURT, PERIODIC }

const ID_PREFIX: String = "frag_"
const MAX_POWER: int = 3
const TRIGGERS: Array[Trigger] = [
	Trigger.PASSIVE, Trigger.ON_HIT, Trigger.ON_HURT, Trigger.PERIODIC
]
const TRIGGER_IDS: Array[String] = ["passivo", "ataque", "dano", "periodico"]
## Nome curto, no nome do item.
const TRIGGER_SHORT: Array[String] = ["passivo", "ataque", "dano", "periódico"]
## Nome da tabela de gatilhos do documento.
const TRIGGER_NAMES: Array[String] = ["Passivo", "Ao atacar", "Ao receber dano", "Periódico"]
const ROMAN: Array[String] = ["", "I", "II", "III"]

# Os itens já montados, pelo id, para cada fragmento ter um `ItemData` só.
static var _items: Dictionary = {}

var type: EvolutionType.Kind
var trigger: Trigger
var power: int


func _init(
	fragment_type: EvolutionType.Kind, fragment_trigger: Trigger, fragment_power: int = 1
) -> void:
	type = fragment_type
	trigger = fragment_trigger
	power = clampi(fragment_power, 1, MAX_POWER)


## O fragmento descrito por um `id` de item, ou `null` se o `id` não é de um fragmento
## válido. O(1).
static func from_item_id(item_id: StringName) -> Fragment:
	var text := String(item_id)
	if not text.begins_with(ID_PREFIX):
		return null
	var parts := text.substr(ID_PREFIX.length()).split("_")
	if parts.size() != 3 or not parts[2].is_valid_int():
		return null
	var kind := EvolutionType.from_id(parts[0])
	var trigger_index := TRIGGER_IDS.find(parts[1])
	var level := parts[2].to_int()
	if kind == EvolutionType.NONE or trigger_index < 0 or level < 1 or level > MAX_POWER:
		return null
	var fragment := Fragment.new(kind as EvolutionType.Kind, trigger_index as Trigger, level)
	# Só a grafia canônica vale ("_01" ou "_+1" não): ids iguais empilham na mochila.
	return fragment if fragment.item_id() == item_id else null


## A energia do núcleo que ele ocupa (CR02).
func energy_cost() -> int:
	return power


func item_id() -> StringName:
	return StringName(
		"%s%s_%s_%d" % [ID_PREFIX, EvolutionType.id_of(type), TRIGGER_IDS[trigger], power]
	)


## "Fogo II (ataque)".
func display_name() -> String:
	return "%s %s (%s)" % [EvolutionType.display_name(type), ROMAN[power], TRIGGER_SHORT[trigger]]


func equals(other: Fragment) -> bool:
	return other != null and other.item_id() == item_id()


## O mesmo fragmento com um poder a menos, ou `null` se ele tinha poder 1: o custo de
## tirá-lo de um núcleo (CR04).
func weakened() -> Fragment:
	return Fragment.new(type, trigger, power - 1) if power > 1 else null


## O texto do efeito, mostrado ao escolher o fragmento (CR06 e UX05).
func describe(tuning: FragmentTuning = null) -> String:
	var values := tuning if tuning != null else FragmentTuning.shared()
	var effect := FragmentText.effect(type, trigger == Trigger.PASSIVE, power, values)
	match trigger:
		Trigger.ON_HIT:
			return (
				"Ao acertar um golpe (no máximo a cada %s s): %s."
				% [FragmentText.number(values.on_hit_cooldown), effect]
			)
		Trigger.ON_HURT:
			return (
				"Ao ser atingido (no máximo a cada %s s): %s."
				% [FragmentText.number(values.on_hurt_cooldown), effect]
			)
		Trigger.PERIODIC:
			return (
				"A cada %s s em combate: %s."
				% [FragmentText.number(values.periodic_interval), effect]
			)
	return "Sempre: %s." % effect


## O item de mochila deste fragmento, montado uma vez e guardado. O(1).
func item() -> ItemData:
	var key := item_id()
	if _items.has(key):
		return _items[key] as ItemData
	var data := ItemData.new()
	data.id = key
	data.display_name = display_name()
	data.description = (
		"Fragmento de %s, poder %d, gasta %d de energia. %s"
		% [EvolutionType.display_name(type).to_lower(), power, energy_cost(), describe()]
	)
	data.category = ItemData.Category.FRAGMENT
	data.tint = EvolutionType.color(type)
	data.glyph = EvolutionType.glyph(type)
	_items[key] = data
	return data
