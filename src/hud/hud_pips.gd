class_name HudPips
extends Control
## Cargas da esquiva no HUD (UI01), ao lado da vida: um losango por carga, cheio quando
## está pronta e vazado quando foi gasta.

const PIP_SIZE: float = 14.0
const GAP: float = 6.0

var _filled: int = 0
var _total: int = 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Informa quantas cargas estão prontas, de quantas.
func set_counts(filled: int, total: int) -> void:
	var wanted_total := maxi(total, 0)
	var wanted_filled := clampi(filled, 0, wanted_total)
	if wanted_filled == _filled and wanted_total == _total:
		return
	_filled = wanted_filled
	_total = wanted_total
	custom_minimum_size = Vector2(_total * (PIP_SIZE + GAP), PIP_SIZE)
	queue_redraw()


func filled() -> int:
	return _filled


## O(n), com n cargas (2 no começo do jogo).
func _draw() -> void:
	var half := PIP_SIZE * 0.5
	for index: int in _total:
		var center := Vector2(index * (PIP_SIZE + GAP) + half, half)
		var points := PackedVector2Array(
			[
				center + Vector2(0.0, -half),
				center + Vector2(half, 0.0),
				center + Vector2(0.0, half),
				center + Vector2(-half, 0.0),
			]
		)
		if index < _filled:
			draw_colored_polygon(points, Palette.PLAYER_TRAIL.lightened(0.2))
		else:
			draw_colored_polygon(points, Palette.HUD_BACK)
		points.append(points[0])
		draw_polyline(points, Palette.TEXT, 1.0)
