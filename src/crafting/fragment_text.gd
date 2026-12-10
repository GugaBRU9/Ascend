class_name FragmentText
extends RefCounted
## Os textos dos efeitos do engaste, com os números do ajuste (CR06 e UX05). Um texto por
## tipo para o gatilho Passivo e outro para os pulsos (os outros três gatilhos).


## O efeito de um fragmento, sem o gatilho: "golpes queimam: 4 de dano por segundo por
## 3 s". `passive` diz se o gatilho é o Passivo (os outros três são pulsos); recebe um
## booleano, e não o gatilho do `Fragment`, para este script não depender daquele.
static func effect(
	kind: EvolutionType.Kind, passive: bool, power: int, t: FragmentTuning
) -> String:
	if passive:
		return _passive(kind, power, t)
	return _pulse(kind, power, t)


## Um número curto, com vírgula: 2.5 vira "2,5" e 3.0 vira "3".
static func number(value: float) -> String:
	var text := ("%.2f" % value).rstrip("0").rstrip(".")
	return text.replace(".", ",")


static func percent(fraction: float) -> String:
	return "%d%%" % roundi(fraction * 100.0)


static func _passive(kind: EvolutionType.Kind, p: int, t: FragmentTuning) -> String:
	match kind:
		EvolutionType.Kind.SPEED:
			return "+%s de velocidade de movimento e de ataque" % percent(t.speed_passive * p)
		EvolutionType.Kind.STRENGTH:
			return "+%s de dano" % percent(t.strength_passive * p)
		EvolutionType.Kind.VIGOR:
			return "-%s de dano recebido" % percent(t.vigor_passive * p)
		EvolutionType.Kind.MIND:
			return "a esquiva recarrega %s mais rápido" % percent(t.mind_passive * p)
		EvolutionType.Kind.FIRE:
			return (
				"os golpes queimam: %s de dano por segundo por %s s"
				% [number(t.fire_passive_dps * p), number(t.burn_time)]
			)
		EvolutionType.Kind.ENERGY:
			return (
				"os golpes saltam para outro infectado a até %s m, com %s do dano"
				% [number(t.energy_chain_radius), percent(t.energy_chain * p)]
			)
		EvolutionType.Kind.WATER:
			return (
				"os golpes deixam o alvo %s mais lento por %s s"
				% [percent(t.water_slow * p), number(t.slow_time)]
			)
		EvolutionType.Kind.EARTH:
			return (
				"-%s de dano recebido e os golpes empurram %s m"
				% [percent(t.earth_passive * p), number(t.earth_push * p)]
			)
	return "+%s m de alcance do golpe" % number(t.air_reach * p)


static func _pulse(kind: EvolutionType.Kind, p: int, t: FragmentTuning) -> String:
	var radius := number(t.pulse_radius)
	match kind:
		EvolutionType.Kind.SPEED:
			return (
				"%s s de +%s de velocidade de movimento e de ataque"
				% [number(t.buff_time), percent(t.speed_pulse * p)]
			)
		EvolutionType.Kind.STRENGTH:
			return "%s s de +%s de dano" % [number(t.buff_time), percent(t.strength_pulse * p)]
		EvolutionType.Kind.VIGOR:
			return "recupera %s de vida" % number(t.vigor_pulse_heal * p)
		EvolutionType.Kind.MIND:
			return "devolve uma carga de esquiva"
		EvolutionType.Kind.FIRE:
			return (
				"queima quem está a até %s m: %s de dano por segundo por %s s"
				% [radius, number(t.fire_pulse_dps * p), number(t.burn_time)]
			)
		EvolutionType.Kind.ENERGY:
			return (
				"atordoa quem está a até %s m por %s s"
				% [radius, number(t.stun_base + t.stun_per_power * p)]
			)
		EvolutionType.Kind.WATER:
			return (
				"recupera %s de vida e deixa quem está a até %s m %s mais lento por %s s"
				% [
					number(t.water_pulse_heal * p),
					radius,
					percent(t.water_pulse_slow),
					number(t.slow_time)
				]
			)
		EvolutionType.Kind.EARTH:
			return (
				"empurra quem está a até %s m por %s m"
				% [radius, number(t.earth_pulse_push_base + t.earth_pulse_push * p)]
			)
	return (
		"%s s de +%s m de alcance do golpe" % [number(t.buff_time), number(t.air_pulse_reach * p)]
	)
