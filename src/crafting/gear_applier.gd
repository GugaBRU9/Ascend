class_name GearApplier
extends RefCounted
## Aplica no mundo o que o engaste decide (CR01): os pulsos dos fragmentos, o que cada
## golpe faz a mais e as combinações de vizinhos. O `Player` chama, com o `Wielder` que o
## representa; as regras de quando cada coisa acontece ficam em `GearEffects`.
##
## Toda busca de infectados passa pela grade espacial do `EnemyField` (O(c + k)).


## Um golpe do protagonista acertou `struck`. Aplica os efeitos de cada golpe, as
## combinações e os pulsos "ao atacar". Devolve os pulsos que dispararam.
static func on_strike(
	user: Wielder, hit: HitInfo, struck: Array[Infected], charged: bool, field: EnemyField
) -> PackedInt32Array:
	var gear := user.gear
	var stats := gear.stats
	var t := gear.tuning
	var fired := gear.on_hit()
	for infected: Infected in struck:
		if not infected.is_affectable():
			continue
		_strike_extras(user, hit, infected, gear, field)
		if charged and stats.has_combo(FragmentCombo.Kind.QUAKE):
			_quake(infected, field, t)
	if gear.shock_due() and not struck.is_empty():
		_shock(struck[0].position_m(), field, t)
	apply_pulses(fired, user, field)
	return fired


## Aplica os pulsos `indices` de `user.gear.stats.pulses`, em volta de quem usa o engaste;
## cada um sai também pelo sinal `Wielder.pulsed`.
static func apply_pulses(indices: PackedInt32Array, user: Wielder, field: EnemyField) -> void:
	var gear := user.gear
	for index: int in indices:
		var fragment := gear.stats.pulses[index]
		_pulse(fragment.type, gear.pulse_strength(index), user, field)
		user.pulsed.emit(fragment.type)


static func _strike_extras(
	user: Wielder, hit: HitInfo, infected: Infected, gear: GearEffects, field: EnemyField
) -> void:
	var stats := gear.stats
	var t := gear.tuning
	var ailments := infected.ailments
	if stats.burn_dps > 0.0:
		ailments.burn(stats.burn_dps, t.burn_time)
	if stats.has_combo(FragmentCombo.Kind.SPREADING_FLAMES):
		ailments.burn(maxf(stats.burn_dps, t.spread_dps), t.burn_time)
		for neighbor: Infected in _near(field, infected.position_m(), t.spread_radius, infected):
			neighbor.ailments.burn(t.spread_dps, t.burn_time)
	if stats.slow > 0.0:
		ailments.slow_down(stats.slow, t.slow_time)
	if stats.push_m > 0.0:
		ailments.push(_away(user.position_m, infected.position_m()) * stats.push_m)
	if stats.chain_ratio > 0.0:
		var others := _near(field, infected.position_m(), t.energy_chain_radius, infected)
		if not others.is_empty():
			others[0].take_damage(hit.damage * stats.chain_ratio)


# Água com Energia: dano e atordoamento em volta do alvo.
static func _shock(center_m: Vector2, field: EnemyField, t: FragmentTuning) -> void:
	for infected: Infected in _near(field, center_m, t.pulse_radius):
		infected.ailments.stun(t.shock_stun)
		infected.take_damage(t.shock_damage)


# Terra com Força: o golpe carregado derruba também quem está perto do alvo. Quem já
# está no chão fica como está: um golpe nele o finalizaria.
static func _quake(target: Infected, field: EnemyField, t: FragmentTuning) -> void:
	for neighbor: Infected in _near(field, target.position_m(), t.quake_radius, target):
		if neighbor.brain.is_downed():
			continue
		var knock := HitInfo.new()
		knock.origin = target.position_m()
		knock.direction = _away(target.position_m(), neighbor.position_m())
		knock.knocks_down = true
		knock.knockback = t.quake_knockback
		neighbor.take_hit(knock)


static func _pulse(
	kind: EvolutionType.Kind, strength: float, user: Wielder, field: EnemyField
) -> void:
	var t := user.gear.tuning
	var center := user.position_m
	match kind:
		EvolutionType.Kind.SPEED:
			user.gear.start_buff(kind, t.speed_pulse * strength)
		EvolutionType.Kind.STRENGTH:
			user.gear.start_buff(kind, t.strength_pulse * strength)
		EvolutionType.Kind.AIR:
			user.gear.start_buff(kind, t.air_pulse_reach * strength)
		EvolutionType.Kind.VIGOR:
			user.health.heal(t.vigor_pulse_heal * strength)
		EvolutionType.Kind.MIND:
			user.dodge_restored.emit()
		EvolutionType.Kind.FIRE:
			for infected: Infected in _near(field, center, t.pulse_radius):
				infected.ailments.burn(t.fire_pulse_dps * strength, t.burn_time)
		EvolutionType.Kind.ENERGY:
			for infected: Infected in _near(field, center, t.pulse_radius):
				infected.ailments.stun(t.stun_base + t.stun_per_power * strength)
		EvolutionType.Kind.WATER:
			user.health.heal(t.water_pulse_heal * strength)
			for infected: Infected in _near(field, center, t.pulse_radius):
				infected.ailments.slow_down(t.water_pulse_slow, t.slow_time)
		EvolutionType.Kind.EARTH:
			var distance := t.earth_pulse_push_base + t.earth_pulse_push * strength
			for infected: Infected in _near(field, center, t.pulse_radius):
				infected.ailments.push(_away(center, infected.position_m()) * distance)


static func _near(
	field: EnemyField, center_m: Vector2, radius_m: float, except: Infected = null
) -> Array[Infected]:
	var found: Array[Infected] = []
	if field != null:
		field.infected_near(center_m, radius_m, found, except)
	return found


static func _away(from_m: Vector2, to_m: Vector2) -> Vector2:
	var offset := to_m - from_m
	return offset.normalized() if not offset.is_zero_approx() else Vector2.RIGHT
