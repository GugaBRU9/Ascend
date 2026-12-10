class_name EvolutionBonuses
extends RefCounted
## O que os pontos de evolução dão (RF12 e a tabela de tipos), já com o retorno
## decrescente e o bônus de estágio (RF09). Recalculado quando a evolução muda.
##
## Velocidade: passo e golpe. Força: dano. Vigor: vida máxima e resistência. Mente:
## recarga das habilidades. Ar: recarga da esquiva e alcance. Terra: resistência. Fogo,
## Energia e Água fortalecem a habilidade do próprio tipo. Sem pontos, tudo vale 1 (ou 0).

var move_scale: float = 1.0
var recovery_time_scale: float = 1.0
var damage_scale: float = 1.0
var bonus_max_health: float = 0.0
var damage_taken_scale: float = 1.0
var dodge_recharge_scale: float = 1.0
var reach_bonus: float = 0.0
var cooldown_scale: float = 1.0

var _power: PackedFloat32Array = PackedFloat32Array()


## Os bônus de `state`. O(9).
static func from_state(state: EvolutionState) -> EvolutionBonuses:
	var bonuses := EvolutionBonuses.new()
	var t := state.tuning
	var half := t.half_points
	var kinds := EvolutionType.Kind
	var stage_gain := (state.stage() - 1) * t.stage_bonus
	bonuses.move_scale = 1.0 + _gain(state, kinds.SPEED, t.speed_move, half)
	bonuses.recovery_time_scale = 1.0 - _gain(state, kinds.SPEED, t.speed_recovery, half)
	bonuses.damage_scale = (
		(1.0 + _gain(state, kinds.STRENGTH, t.strength_damage, half)) * (1.0 + stage_gain)
	)
	bonuses.bonus_max_health = _gain(state, kinds.VIGOR, t.vigor_health, half)
	bonuses.bonus_max_health += 100.0 * stage_gain
	bonuses.damage_taken_scale = (
		(1.0 - _gain(state, kinds.VIGOR, t.vigor_reduction, half))
		* (1.0 - _gain(state, kinds.EARTH, t.earth_reduction, half))
	)
	bonuses.cooldown_scale = 1.0 - _gain(state, kinds.MIND, t.mind_cooldown, half)
	bonuses.dodge_recharge_scale = 1.0 - _gain(state, kinds.AIR, t.air_dodge, half)
	bonuses.reach_bonus = _gain(state, kinds.AIR, t.air_reach, half)
	bonuses._power.resize(kinds.size())
	for kind: int in kinds.size():
		bonuses._power[kind] = 1.0 + _gain(state, kind, t.ability_power, half)
	return bonuses


## A força das habilidades do tipo `kind`: 1 mais o bônus dos pontos nele.
func ability_power(kind: int) -> float:
	return _power[kind] if kind >= 0 and kind < _power.size() else 1.0


static func _gain(state: EvolutionState, kind: int, cap: float, half: float) -> float:
	return EvolutionCurve.diminishing(cap, state.points_in(kind), half)
