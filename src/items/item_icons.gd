class_name ItemIcons
extends RefCounted
## Ícone provisório de um item, desenhado com formas simples (RV01): a forma diz a
## categoria, a cor é a do item e as letras o distinguem dos parecidos (RV05).

const GLYPH_COLOR := Color("0b0d10")
const OUTLINE_WIDTH: float = 1.0
## Quanto do retângulo as letras ocupam, na altura.
const GLYPH_SCALE: float = 0.42


## Desenha o ícone de `item` dentro de `rect`. O(1).
static func draw(canvas: CanvasItem, item: ItemData, rect: Rect2) -> void:
	if item == null:
		return
	var shape := _shape(item.category, rect)
	canvas.draw_colored_polygon(shape, item.tint)
	shape.append(shape[0])
	canvas.draw_polyline(shape, Palette.TEXT, OUTLINE_WIDTH)
	if item.glyph.is_empty():
		return
	var font_size := maxi(roundi(rect.size.y * GLYPH_SCALE), 8)
	var baseline := rect.position + Vector2(0.0, rect.size.y * 0.5 + font_size * 0.36)
	canvas.draw_string(
		ThemeDB.fallback_font,
		baseline,
		item.glyph,
		HORIZONTAL_ALIGNMENT_CENTER,
		rect.size.x,
		font_size,
		GLYPH_COLOR
	)


# Remédio: cruz. Água: gota. Comida: losango. Fragmento: hexágono. Outros: quadrado.
static func _shape(category: ItemData.Category, rect: Rect2) -> PackedVector2Array:
	match category:
		ItemData.Category.MEDICINE:
			return _points(
				rect,
				[
					Vector2(0.3, 0.0),
					Vector2(0.7, 0.0),
					Vector2(0.7, 0.3),
					Vector2(1.0, 0.3),
					Vector2(1.0, 0.7),
					Vector2(0.7, 0.7),
					Vector2(0.7, 1.0),
					Vector2(0.3, 1.0),
					Vector2(0.3, 0.7),
					Vector2(0.0, 0.7),
					Vector2(0.0, 0.3),
					Vector2(0.3, 0.3),
				]
			)
		ItemData.Category.WATER:
			return _points(
				rect,
				[
					Vector2(0.5, 0.0),
					Vector2(0.85, 0.5),
					Vector2(0.9, 0.72),
					Vector2(0.75, 0.93),
					Vector2(0.5, 1.0),
					Vector2(0.25, 0.93),
					Vector2(0.1, 0.72),
					Vector2(0.15, 0.5),
				]
			)
		ItemData.Category.FOOD:
			return _points(
				rect, [Vector2(0.5, 0.0), Vector2(1.0, 0.5), Vector2(0.5, 1.0), Vector2(0.0, 0.5)]
			)
		ItemData.Category.FRAGMENT:
			return _points(
				rect,
				[
					Vector2(0.25, 0.05),
					Vector2(0.75, 0.05),
					Vector2(1.0, 0.5),
					Vector2(0.75, 0.95),
					Vector2(0.25, 0.95),
					Vector2(0.0, 0.5),
				]
			)
		_:
			return _points(
				rect, [Vector2(0.1, 0.1), Vector2(0.9, 0.1), Vector2(0.9, 0.9), Vector2(0.1, 0.9)]
			)


static func _points(rect: Rect2, fractions: Array[Vector2]) -> PackedVector2Array:
	var points := PackedVector2Array()
	for fraction: Vector2 in fractions:
		points.append(rect.position + rect.size * fraction)
	return points
