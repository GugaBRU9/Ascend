class_name ThreatCompass
extends RefCounted
## Conta do alerta de ameaça (UI01): para onde apontar quando um infectado fora da tela
## persegue o jogador.
##
## A tela é dividida em setores, e cada setor mostra no máximo uma marca, a do infectado
## mais próximo dali. Uma horda inteira vinda de um lado vira uma marca só.

const SECTORS: int = 12


## Direções das marcas, a partir do centro da tela: uma por setor com algum perseguidor
## fora de `view` (o retângulo do mundo que aparece na tela). O(n), com n perseguidores.
static func directions(view: Rect2, hunters: PackedVector2Array) -> PackedVector2Array:
	var center := view.get_center()
	var nearest := PackedVector2Array()
	nearest.resize(SECTORS)
	var best := PackedFloat32Array()
	best.resize(SECTORS)
	best.fill(INF)
	for position: Vector2 in hunters:
		if view.has_point(position):
			continue
		var offset := position - center
		var sector := posmod(floori(offset.angle() / TAU * SECTORS), SECTORS)
		var distance := offset.length_squared()
		if distance < best[sector]:
			best[sector] = distance
			nearest[sector] = offset
	var result := PackedVector2Array()
	for sector: int in SECTORS:
		if best[sector] < INF:
			result.append(nearest[sector].normalized())
	return result


## Ponto da borda de uma tela de tamanho `size`, recuado `margin`, na direção dada a partir
## do centro. É onde a marca é desenhada. O(1).
static func edge_point(size: Vector2, direction: Vector2, margin: float) -> Vector2:
	var half := size * 0.5 - Vector2(margin, margin)
	var center := size * 0.5
	if direction.is_zero_approx() or half.x <= 0.0 or half.y <= 0.0:
		return center
	var scale_x := half.x / absf(direction.x) if not is_zero_approx(direction.x) else INF
	var scale_y := half.y / absf(direction.y) if not is_zero_approx(direction.y) else INF
	return center + direction * minf(scale_x, scale_y)
