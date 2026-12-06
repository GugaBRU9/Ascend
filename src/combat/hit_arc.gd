class_name HitArc
extends RefCounted
## Geometria de um golpe: um setor de círculo à frente de quem bate.
##
## Regra pura. As posições e distâncias usam a mesma unidade; os ângulos são em radianos.


## Diz se um alvo redondo encosta no setor de alcance `reach` e abertura total `arc`,
## que sai de `origin` na direção `direction`. O(1).
static func covers(
	origin: Vector2, direction: Vector2, reach: float, arc: float, target: Vector2, radius: float
) -> bool:
	var to_target := target - origin
	var distance := to_target.length()
	if distance > reach + radius:
		return false
	# Alvo em cima de quem bate: acerta em qualquer direção.
	if distance <= radius:
		return true
	# O alvo ocupa um ângulo próprio; basta a borda dele entrar no arco.
	var half_arc := arc * 0.5 + asin(clampf(radius / distance, 0.0, 1.0))
	return absf(direction.angle_to(to_target)) <= half_arc
