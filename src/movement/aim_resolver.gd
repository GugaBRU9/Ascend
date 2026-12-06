class_name AimResolver
extends RefCounted
## Decide a direção do ataque (MV12).
##
## No teclado e mouse, a direção é a do cursor. No controle, é a do analógico esquerdo, com
## uma correção leve na direção do inimigo mais próximo. Regra pura; as posições usam a
## mesma unidade do alcance em `Assist`.

## Cursor a menos desta distância do personagem não muda a direção (evita tremer).
const CURSOR_DEADZONE: float = 4.0


## Parâmetros da assistência de mira do controle.
class Assist:
	## Distância máxima do alvo.
	var reach: float
	## Meia-abertura do cone em que um alvo é considerado, em radianos.
	var cone: float
	## Maior correção aplicada à direção, em radianos.
	var max_correction: float

	func _init(assist_reach: float, cone_radians: float, max_correction_radians: float) -> void:
		reach = maxf(assist_reach, 0.0)
		cone = maxf(cone_radians, 0.0)
		max_correction = maxf(max_correction_radians, 0.0)


## Direção do personagem até o cursor. Mantém `fallback` se o cursor está em cima dele. O(1).
static func from_cursor(origin: Vector2, cursor: Vector2, fallback: Vector2) -> Vector2:
	var to_cursor := cursor - origin
	if to_cursor.length() < CURSOR_DEADZONE:
		return fallback
	return to_cursor.normalized()


## Direção do analógico, corrigida para o alvo mais próximo dentro do cone.
## Mantém `fallback` com o analógico solto. O(n) no número de alvos recebidos; quem chama
## deve passar só os alvos próximos (a grade espacial da etapa 2 faz esse corte).
static func from_stick(
	stick: Vector2, fallback: Vector2, origin: Vector2, targets: PackedVector2Array, assist: Assist
) -> Vector2:
	if stick.is_zero_approx():
		return fallback
	var direction := stick.normalized()
	var best_distance := INF
	var best_angle := 0.0
	for target: Vector2 in targets:
		var to_target := target - origin
		var distance := to_target.length()
		if distance > assist.reach or distance >= best_distance or is_zero_approx(distance):
			continue
		var angle := direction.angle_to(to_target)
		if absf(angle) > assist.cone:
			continue
		best_distance = distance
		best_angle = angle
	if best_distance == INF:
		return direction
	return direction.rotated(clampf(best_angle, -assist.max_correction, assist.max_correction))
