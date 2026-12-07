class_name AbilityCaster
extends RefCounted
## Aplica no mundo o efeito de uma habilidade (RF12.4). O `Player` decide quando ela pode
## ser usada e cuida da recarga e do barulho; aqui só o efeito. Do protagonista, só o que
## o `Wielder` mostra.
##
## Toda busca de infectados passa pela grade espacial do `EnemyField` (O(c + k)).


## Usa `ability` com a força `power`, a partir de quem a usa. Devolve quantos infectados
## ela atingiu (a Disparada e a cura da Maré não contam ninguém).
static func cast(ability: AbilityData, power: float, user: Wielder, field: EnemyField) -> int:
	var origin := user.position_m
	match ability.effect:
		AbilityData.Effect.DASH:
			user.abilities.start_dash(ability.amount * power, ability.duration)
			return 0
		AbilityData.Effect.STRIKE:
			return _strike(ability, power, origin, user.aim_direction, field)
		AbilityData.Effect.BURN_CONE:
			var targets := _in_reach(ability, origin, user.aim_direction, field)
			for infected: Infected in targets:
				infected.ailments.burn(ability.amount * power, ability.duration)
			return targets.size()
		AbilityData.Effect.SHOCK_BURST:
			var targets := _in_reach(ability, origin, user.aim_direction, field)
			for infected: Infected in targets:
				infected.ailments.stun(ability.stun_time(power))
				infected.take_damage(ability.amount * power)
			return targets.size()
		AbilityData.Effect.HEAL_SLOW:
			user.health.heal(ability.amount * power)
			var targets := _in_reach(ability, origin, user.aim_direction, field)
			for infected: Infected in targets:
				infected.ailments.slow_down(AbilityData.HEAL_SLOW_FRACTION, ability.duration)
			return targets.size()
		AbilityData.Effect.QUAKE:
			return _quake(ability, power, origin, field)
	return 0


# A Pancada: um golpe à frente que derruba, como o carregado (CB01).
static func _strike(
	ability: AbilityData, power: float, origin: Vector2, direction: Vector2, field: EnemyField
) -> int:
	if field == null:
		return 0
	var hit := _hit(ability, power, origin, direction)
	return field.strike(hit)


# O Tremor derruba quem está em pé em volta. Quem já está no chão fica como está: um
# golpe nele o finalizaria.
static func _quake(ability: AbilityData, power: float, origin: Vector2, field: EnemyField) -> int:
	var count := 0
	for infected: Infected in _in_reach(ability, origin, Vector2.RIGHT, field):
		if infected.brain.is_downed():
			continue
		var offset := infected.position_m() - origin
		var away := offset.normalized() if not offset.is_zero_approx() else Vector2.RIGHT
		if infected.take_hit(_hit(ability, power, origin, away)):
			count += 1
	return count


static func _hit(
	ability: AbilityData, power: float, origin: Vector2, direction: Vector2
) -> HitInfo:
	var hit := HitInfo.new()
	hit.origin = origin
	hit.direction = direction
	hit.reach = ability.radius_m
	hit.arc = deg_to_rad(ability.arc_degrees)
	hit.damage = ability.amount * power
	hit.knocks_down = true
	hit.knockback = ability.knockback
	return hit


# Os infectados vivos no alcance e no arco da habilidade.
static func _in_reach(
	ability: AbilityData, origin: Vector2, direction: Vector2, field: EnemyField
) -> Array[Infected]:
	var found: Array[Infected] = []
	if field == null:
		return found
	field.infected_near(origin, ability.radius_m, found)
	if ability.arc_degrees >= 360.0:
		return found
	var arc := deg_to_rad(ability.arc_degrees)
	var inside: Array[Infected] = []
	for infected: Infected in found:
		var radius := infected.data.body_radius
		if HitArc.covers(origin, direction, ability.radius_m, arc, infected.position_m(), radius):
			inside.append(infected)
	return inside
