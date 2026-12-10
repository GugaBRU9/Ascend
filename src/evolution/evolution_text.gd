class_name EvolutionText
extends RefCounted
## Os textos da evolução (UX05): o que cada tipo dá com os pontos de agora e o que falta
## para liberar a habilidade dele. Só funções estáticas.


## O efeito dos pontos de `state` no tipo `kind`, em uma ou duas frases.
static func type_effect(kind: int, state: EvolutionState) -> String:
	var t := state.tuning
	var points := state.points_in(kind)
	var parts := PackedStringArray()
	match kind:
		EvolutionType.Kind.SPEED:
			parts.append(
				(
					"Passo %s mais rápido e o golpe se recupera %s mais rápido."
					% [_pct(t.speed_move, points, t), _pct(t.speed_recovery, points, t)]
				)
			)
		EvolutionType.Kind.STRENGTH:
			parts.append("Dano %s maior." % _pct(t.strength_damage, points, t))
		EvolutionType.Kind.VIGOR:
			var health := FragmentText.number(_gain(t.vigor_health, points, t))
			var vigor := _pct(t.vigor_reduction, points, t)
			parts.append("Vida máxima +%s e dano recebido %s menor." % [health, vigor])
		EvolutionType.Kind.MIND:
			parts.append("Recarga das habilidades %s menor." % _pct(t.mind_cooldown, points, t))
		EvolutionType.Kind.AIR:
			var reach := FragmentText.number(_gain(t.air_reach, points, t))
			var dodge := _pct(t.air_dodge, points, t)
			parts.append(
				"A esquiva recarrega %s mais rápido e o golpe alcança +%s m." % [dodge, reach]
			)
		EvolutionType.Kind.EARTH:
			parts.append("Dano recebido %s menor." % _pct(t.earth_reduction, points, t))
	var ability := AbilityCatalog.for_type(kind)
	if ability != null:
		parts.append(ability_status(ability, state))
	return " ".join(parts)


## "Libera a Labareda com 3 pontos (faltam 2)." ou "Labareda liberada, força ×1,3."
static func ability_status(ability: AbilityData, state: EvolutionState) -> String:
	var kind := ability.type()
	if state.is_unlocked(ability):
		var power := 1.0 + _gain(state.tuning.ability_power, state.points_in(kind), state.tuning)
		return "%s liberada, força ×%s." % [ability.display_name, FragmentText.number(power)]
	var need := state.tuning.ability_unlock_points
	return (
		"Libera %s com %d pontos (faltam %d)."
		% [ability.display_name, need, need - state.points_in(kind)]
	)


## A linha de cima da aba: nível, estágio, experiência e pontos.
static func header(state: EvolutionState) -> String:
	var xp_text := (
		"nível máximo desta versão"
		if state.is_max_level()
		else "experiência %d de %d" % [state.xp, state.xp_to_next()]
	)
	return (
		"Nível %d · Estágio %d · %s · %d %s para distribuir"
		% [
			state.level,
			state.stage(),
			xp_text,
			state.unspent(),
			"ponto" if state.unspent() == 1 else "pontos",
		]
	)


static func _gain(cap: float, points: int, t: EvolutionTuning) -> float:
	return EvolutionCurve.diminishing(cap, points, t.half_points)


static func _pct(cap: float, points: int, t: EvolutionTuning) -> String:
	return FragmentText.percent(_gain(cap, points, t))
