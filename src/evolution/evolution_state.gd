class_name EvolutionState
extends RefCounted
## A evolução do protagonista (RF05, RF09 e RF12): nível, experiência, os pontos em cada
## um dos 9 tipos, os pontos para distribuir e as duas habilidades equipadas.
##
## Regra pura. Os pontos são livres (RF04 e RF12.1): qualquer tipo, em qualquer ordem. Tirar
## um ponto custa experiência do nível atual (RF05.1); sem experiência bastante, não tira.
## No nível máximo a experiência continua guardada, até `MAX_BANKED_LEVELS` níveis, para
## pagar a redistribuição.

signal changed
## Emitido a cada nível novo, com o nível alcançado.
signal leveled_up(level: int)

const SLOT_COUNT: int = 2
const NO_ABILITY := &""
## Quantos níveis de experiência ficam guardados depois do nível máximo.
const MAX_BANKED_LEVELS: int = 10
const NO_POINTS: String = "Sem pontos para distribuir."
const NO_TYPE: String = "Tipo desconhecido."
const NOTHING_TO_REMOVE: String = "Nenhum ponto em %s."
const NOT_ENOUGH_XP: String = "Experiência insuficiente: precisa de %d, tem %d."
const LOCKED: String = "%s pede %d pontos em %s."
const UNKNOWN_ABILITY: String = "Habilidade desconhecida."
const BAD_SLOT: String = "Espaço inválido."

var tuning: EvolutionTuning
var level: int = 1
## Experiência já juntada para o próximo nível.
var xp: int = 0

var _points: PackedInt32Array = PackedInt32Array()
var _unspent: int = 0
var _equipped: Array[StringName] = [NO_ABILITY, NO_ABILITY]


func _init(t: EvolutionTuning = null) -> void:
	tuning = t if t != null else EvolutionTuning.shared()
	_points.resize(EvolutionType.Kind.size())
	_unspent = tuning.start_points


## Soma experiência e sobe de nível quantas vezes der. Devolve quantos níveis subiu. O(n),
## com n níveis ganhos.
func gain_xp(amount: int) -> int:
	if amount <= 0:
		return 0
	xp += amount
	var gained := 0
	while level < tuning.level_cap and xp >= xp_to_next():
		xp -= xp_to_next()
		level += 1
		_unspent += tuning.points_per_level
		gained += 1
		leveled_up.emit(level)
	if level >= tuning.level_cap:
		xp = mini(xp, xp_to_next() * MAX_BANKED_LEVELS)
	changed.emit()
	return gained


func xp_to_next() -> int:
	return EvolutionCurve.xp_to_next(level, tuning)


func stage() -> int:
	return EvolutionCurve.stage_of(level, tuning)


func is_max_level() -> bool:
	return level >= tuning.level_cap


func unspent() -> int:
	return _unspent


func points_in(kind: int) -> int:
	return _points[kind] if EvolutionType.is_valid(kind) else 0


## Põe um ponto no tipo `kind`. Devolve o problema, ou vazio.
func invest(kind: int) -> String:
	if not EvolutionType.is_valid(kind):
		return NO_TYPE
	if _unspent <= 0:
		return NO_POINTS
	_unspent -= 1
	_points[kind] += 1
	changed.emit()
	return ""


## A experiência que tirar um ponto custa agora (RF05.1).
func refund_cost() -> int:
	return ceili(xp_to_next() * tuning.respec_cost_ratio)


## Tira um ponto do tipo `kind` e o devolve para distribuir, pagando `refund_cost()`. Uma
## habilidade que deixa de estar liberada sai do espaço. Devolve o problema, ou vazio.
func refund(kind: int) -> String:
	if not EvolutionType.is_valid(kind):
		return NO_TYPE
	if _points[kind] <= 0:
		return NOTHING_TO_REMOVE % EvolutionType.display_name(kind)
	var cost := refund_cost()
	if xp < cost:
		return NOT_ENOUGH_XP % [cost, xp]
	xp -= cost
	_points[kind] -= 1
	_unspent += 1
	for slot: int in SLOT_COUNT:
		var ability := AbilityCatalog.find(_equipped[slot])
		if ability != null and not is_unlocked(ability):
			_equipped[slot] = NO_ABILITY
	changed.emit()
	return ""


func is_unlocked(ability: AbilityData) -> bool:
	return ability != null and points_in(ability.type()) >= tuning.ability_unlock_points


## Põe a habilidade `ability_id` no espaço `slot` (0 é Q ou LB, 1 é F ou RB). Se ela
## estava no outro espaço, sai de lá. Devolve o problema, ou vazio.
func equip(slot: int, ability_id: StringName) -> String:
	if slot < 0 or slot >= SLOT_COUNT:
		return BAD_SLOT
	var ability := AbilityCatalog.find(ability_id)
	if ability == null:
		return UNKNOWN_ABILITY
	if not is_unlocked(ability):
		return (
			LOCKED
			% [
				ability.display_name,
				tuning.ability_unlock_points,
				EvolutionType.display_name(ability.type()),
			]
		)
	for other: int in SLOT_COUNT:
		if _equipped[other] == ability_id:
			_equipped[other] = NO_ABILITY
	_equipped[slot] = ability_id
	changed.emit()
	return ""


func unequip(slot: int) -> void:
	if slot >= 0 and slot < SLOT_COUNT and _equipped[slot] != NO_ABILITY:
		_equipped[slot] = NO_ABILITY
		changed.emit()


## O id da habilidade no espaço `slot`, ou vazio.
func equipped(slot: int) -> StringName:
	return _equipped[slot] if slot >= 0 and slot < SLOT_COUNT else NO_ABILITY


## O espaço em que `ability_id` está, ou -1.
func slot_of(ability_id: StringName) -> int:
	return _equipped.find(ability_id) if ability_id != NO_ABILITY else -1


## Para o salvamento (etapa 9). Só tipos simples.
func to_dict() -> Dictionary:
	var points := []
	for value: int in _points:
		points.append(value)
	return {
		"level": level,
		"xp": xp,
		"points": points,
		"unspent": _unspent,
		"equipped": [String(_equipped[0]), String(_equipped[1])],
	}


## Monta a evolução a partir do que foi salvo, conferindo cada campo. Um valor fora da
## faixa é corrigido; pontos que não batem com o nível voltam todos para distribuir; uma
## habilidade desconhecida ou não liberada sai do espaço. `problems` diz o que mudou.
static func from_dict(
	data: Dictionary, problems: PackedStringArray = PackedStringArray(), t: EvolutionTuning = null
) -> EvolutionState:
	var state := EvolutionState.new(t)
	state.level = _int_in(data.get("level"), 1, state.tuning.level_cap, "nível", problems)
	var most := state.xp_to_next() - 1
	if state.is_max_level():
		most = state.xp_to_next() * MAX_BANKED_LEVELS
	state.xp = _int_in(data.get("xp"), 0, most, "experiência", problems)
	state._read_points(data.get("points"), data.get("unspent"), problems)
	var equipped: Variant = data.get("equipped", [])
	for slot: int in SLOT_COUNT:
		var raw: Variant = equipped[slot] if equipped is Array and slot < equipped.size() else ""
		if not raw is String:
			problems.append("espaço %d inválido" % (slot + 1))
		elif not (raw as String).is_empty():
			var problem := state.equip(slot, StringName(raw as String))
			if not problem.is_empty():
				problems.append("espaço %d: %s" % [slot + 1, problem])
	return state


func _read_points(raw_points: Variant, raw_unspent: Variant, problems: PackedStringArray) -> void:
	var total := EvolutionCurve.points_at(level, tuning)
	var valid := raw_points is Array and (raw_points as Array).size() == _points.size()
	var sum := 0
	if valid:
		for index: int in _points.size():
			var value: Variant = (raw_points as Array)[index]
			if not _is_whole(value) or int(value) < 0:
				valid = false
				break
			_points[index] = int(value)
			sum += int(value)
	var unspent := int(raw_unspent) if _is_whole(raw_unspent) else -1
	if not valid or unspent < 0 or sum + unspent != total:
		problems.append("pontos não batem com o nível; todos voltam para distribuir")
		_points.fill(0)
		unspent = total
	_unspent = unspent


static func _int_in(
	value: Variant, low: int, high: int, what: String, problems: PackedStringArray
) -> int:
	if not _is_whole(value):
		problems.append("%s inválido" % what)
		return low
	var number := int(value)
	if number < low or number > high:
		problems.append("%s fora da faixa" % what)
	return clampi(number, low, high)


# Números do JSON chegam como float: vale só o que é inteiro.
static func _is_whole(value: Variant) -> bool:
	if value is int:
		return true
	return value is float and is_finite(value) and value == floorf(value) and absf(value) < 1e15
