class_name GearStats
extends RefCounted
## O que um núcleo dá ao protagonista, calculado dos fragmentos encaixados (CR01 a CR03):
## os bônus fixos dos fragmentos passivos, o que cada golpe faz a mais, os fragmentos de
## pulso (os outros três gatilhos), as combinações de vizinhos e a ressonância.
##
## Regra pura. Os bônus somam e param nos limites do ajuste (CD04). Na ressonância, os
## efeitos do tipo ressonante são multiplicados.

## Bônus fixos, já com os limites aplicados.
var speed_bonus: float = 0.0
var damage_bonus: float = 0.0
var damage_reduction: float = 0.0
var dodge_bonus: float = 0.0
var reach_bonus: float = 0.0
## O que cada golpe que acerta faz a mais.
var burn_dps: float = 0.0
var chain_ratio: float = 0.0
var slow: float = 0.0
var push_m: float = 0.0
## Os fragmentos que agem por gatilho, com o multiplicador de cada um (ressonância).
var pulses: Array[Fragment] = []
var pulse_scales: PackedFloat32Array = PackedFloat32Array()
var combos: Array[int] = []
var resonance: int = EvolutionType.NONE


## Calcula o que o núcleo dá. Sem núcleo, nada. O(s), com s encaixes.
static func from_core(core: FragmentCore, t: FragmentTuning) -> GearStats:
	var stats := GearStats.new()
	if core == null:
		return stats
	stats.resonance = core.resonance()
	stats.combos = core.combos()
	for fragment: Fragment in core.fragments():
		var scale := t.resonance_scale if fragment.type == stats.resonance else 1.0
		if fragment.trigger == Fragment.Trigger.PASSIVE:
			stats._add_passive(fragment.type, fragment.power * scale, t)
		else:
			stats.pulses.append(fragment)
			stats.pulse_scales.append(scale)
	stats.speed_bonus = minf(stats.speed_bonus, t.max_speed_bonus)
	stats.damage_bonus = minf(stats.damage_bonus, t.max_damage_bonus)
	stats.damage_reduction = minf(stats.damage_reduction, t.max_damage_reduction)
	stats.dodge_bonus = minf(stats.dodge_bonus, t.max_dodge_bonus)
	stats.reach_bonus = minf(stats.reach_bonus, t.max_reach_bonus)
	stats.slow = minf(stats.slow, t.max_slow)
	return stats


## Verdadeiro se nenhum fragmento faz nada a cada golpe.
func strikes_plainly() -> bool:
	return burn_dps <= 0.0 and chain_ratio <= 0.0 and slow <= 0.0 and push_m <= 0.0


func has_combo(kind: FragmentCombo.Kind) -> bool:
	return combos.has(kind)


func _add_passive(kind: EvolutionType.Kind, amount: float, t: FragmentTuning) -> void:
	match kind:
		EvolutionType.Kind.SPEED:
			speed_bonus += t.speed_passive * amount
		EvolutionType.Kind.STRENGTH:
			damage_bonus += t.strength_passive * amount
		EvolutionType.Kind.VIGOR:
			damage_reduction += t.vigor_passive * amount
		EvolutionType.Kind.MIND:
			dodge_bonus += t.mind_passive * amount
		EvolutionType.Kind.FIRE:
			burn_dps += t.fire_passive_dps * amount
		EvolutionType.Kind.ENERGY:
			chain_ratio += t.energy_chain * amount
		EvolutionType.Kind.WATER:
			slow += t.water_slow * amount
		EvolutionType.Kind.EARTH:
			damage_reduction += t.earth_passive * amount
			push_m += t.earth_push * amount
		EvolutionType.Kind.AIR:
			reach_bonus += t.air_reach * amount
