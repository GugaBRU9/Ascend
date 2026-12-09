class_name MenuIcons
extends RefCounted
## Ícones das opções dos menus (UX04), desenhados com formas simples: o jogo não tem
## arquivos de imagem por enquanto (RV01).
##
## Cada ícone cabe num quadrado; `draw` o desenha no retângulo dado.

const CONTINUE := &"continuar"
const NEW_GAME := &"novo"
const LOAD := &"carregar"
const TRANSFER := &"transferir"
const ERASE := &"apagar"
const OPTIONS := &"opcoes"
const HOME := &"inicio"
const QUIT := &"sair"
const VIDEO := &"video"
const CONTROLS := &"controles"
const LANGUAGE := &"idioma"
const BACKPACK := &"mochila"
const EVOLUTION := &"evolucao"
const MAP := &"mapa"
const JOURNAL := &"diario"
const LINE: float = 2.0


## Desenha o ícone `icon` dentro de `rect`, com a cor dada. Um nome desconhecido não
## desenha nada. O(1).
static func draw(canvas: CanvasItem, icon: StringName, rect: Rect2, color: Color) -> void:
	var o := rect.position
	var s := rect.size
	var c := rect.get_center()
	match icon:
		CONTINUE:
			canvas.draw_colored_polygon(_points(o, s, [0.2, 0.1, 0.9, 0.5, 0.2, 0.9]), color)
		NEW_GAME:
			canvas.draw_rect(Rect2(o + s * Vector2(0.42, 0.1), s * Vector2(0.16, 0.8)), color)
			canvas.draw_rect(Rect2(o + s * Vector2(0.1, 0.42), s * Vector2(0.8, 0.16)), color)
		LOAD:
			canvas.draw_rect(Rect2(o + s * Vector2(0.08, 0.3), s * Vector2(0.84, 0.55)), color)
			canvas.draw_rect(Rect2(o + s * Vector2(0.08, 0.15), s * Vector2(0.4, 0.2)), color)
		TRANSFER:
			canvas.draw_colored_polygon(
				_points(
					o,
					s,
					[0.1, 0.3, 0.6, 0.3, 0.6, 0.12, 0.92, 0.38, 0.6, 0.6, 0.6, 0.44, 0.1, 0.44]
				),
				color
			)
			canvas.draw_colored_polygon(
				_points(
					o,
					s,
					[0.9, 0.58, 0.4, 0.58, 0.4, 0.42, 0.08, 0.66, 0.4, 0.9, 0.4, 0.72, 0.9, 0.72]
				),
				color
			)
		ERASE:
			# Uma lixeira: a tampa, a alça e o corpo.
			canvas.draw_line(o + s * Vector2(0.12, 0.22), o + s * Vector2(0.88, 0.22), color, LINE)
			canvas.draw_rect(Rect2(o + s * Vector2(0.38, 0.08), s * Vector2(0.24, 0.14)), color)
			canvas.draw_colored_polygon(
				_points(o, s, [0.2, 0.3, 0.8, 0.3, 0.72, 0.92, 0.28, 0.92]), color
			)
		OPTIONS:
			canvas.draw_arc(c, s.x * 0.3, 0.0, TAU, 24, color, LINE * 1.5)
			for step: int in 8:
				var direction := Vector2.from_angle(step * TAU / 8.0)
				canvas.draw_line(
					c + direction * s.x * 0.3, c + direction * s.x * 0.48, color, LINE * 1.5
				)
		HOME:
			canvas.draw_colored_polygon(_points(o, s, [0.5, 0.08, 0.95, 0.5, 0.05, 0.5]), color)
			canvas.draw_rect(Rect2(o + s * Vector2(0.2, 0.5), s * Vector2(0.6, 0.42)), color)
		QUIT:
			canvas.draw_line(o + s * 0.15, o + s * 0.85, color, LINE * 1.5)
			canvas.draw_line(
				o + s * Vector2(0.85, 0.15), o + s * Vector2(0.15, 0.85), color, LINE * 1.5
			)
		VIDEO:
			canvas.draw_rect(
				Rect2(o + s * Vector2(0.06, 0.15), s * Vector2(0.88, 0.55)), color, false, LINE
			)
			canvas.draw_rect(Rect2(o + s * Vector2(0.3, 0.8), s * Vector2(0.4, 0.1)), color)
		CONTROLS:
			canvas.draw_rect(
				Rect2(o + s * Vector2(0.05, 0.28), s * Vector2(0.9, 0.44)), color, false, LINE
			)
			canvas.draw_circle(o + s * Vector2(0.3, 0.5), s.x * 0.08, color)
			canvas.draw_circle(o + s * Vector2(0.7, 0.5), s.x * 0.08, color)
		LANGUAGE:
			canvas.draw_arc(c, s.x * 0.42, 0.0, TAU, 24, color, LINE)
			canvas.draw_line(
				c - Vector2(s.x * 0.42, 0.0), c + Vector2(s.x * 0.42, 0.0), color, LINE
			)
			canvas.draw_line(
				c - Vector2(0.0, s.y * 0.42), c + Vector2(0.0, s.y * 0.42), color, LINE
			)
		BACKPACK:
			canvas.draw_rect(Rect2(o + s * Vector2(0.18, 0.28), s * Vector2(0.64, 0.64)), color)
			canvas.draw_arc(o + s * Vector2(0.5, 0.28), s.x * 0.18, PI, TAU, 12, color, LINE)
		EVOLUTION:
			canvas.draw_colored_polygon(
				_points(
					o,
					s,
					[0.5, 0.05, 0.92, 0.5, 0.64, 0.5, 0.64, 0.95, 0.36, 0.95, 0.36, 0.5, 0.08, 0.5]
				),
				color
			)
		MAP:
			canvas.draw_polyline(
				_points(
					o,
					s,
					[
						0.08,
						0.2,
						0.36,
						0.1,
						0.64,
						0.2,
						0.92,
						0.1,
						0.92,
						0.8,
						0.64,
						0.9,
						0.36,
						0.8,
						0.08,
						0.9,
						0.08,
						0.2
					]
				),
				color,
				LINE
			)
			canvas.draw_line(o + s * Vector2(0.36, 0.1), o + s * Vector2(0.36, 0.8), color, LINE)
			canvas.draw_line(o + s * Vector2(0.64, 0.2), o + s * Vector2(0.64, 0.9), color, LINE)
		JOURNAL:
			canvas.draw_rect(
				Rect2(o + s * Vector2(0.15, 0.08), s * Vector2(0.7, 0.84)), color, false, LINE
			)
			canvas.draw_line(o + s * Vector2(0.32, 0.08), o + s * Vector2(0.32, 0.92), color, LINE)
			canvas.draw_line(o + s * Vector2(0.45, 0.35), o + s * Vector2(0.72, 0.35), color, LINE)
			canvas.draw_line(o + s * Vector2(0.45, 0.55), o + s * Vector2(0.72, 0.55), color, LINE)


## Os nomes de todos os ícones, para os testes conferirem que nenhum menu usa um que não
## existe.
static func names() -> Array[StringName]:
	return [
		CONTINUE,
		NEW_GAME,
		LOAD,
		TRANSFER,
		ERASE,
		OPTIONS,
		HOME,
		QUIT,
		VIDEO,
		CONTROLS,
		LANGUAGE,
		BACKPACK,
		EVOLUTION,
		MAP,
		JOURNAL,
	]


# Pontos de um polígono a partir de pares (x, y) em frações do retângulo.
static func _points(origin: Vector2, size: Vector2, fractions: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index: int in range(0, fractions.size(), 2):
		points.append(origin + size * Vector2(fractions[index], fractions[index + 1]))
	return points
