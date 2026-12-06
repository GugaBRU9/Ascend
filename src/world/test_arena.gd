extends Node2D
## Sala de testes da etapa 1: um espaço fechado para conferir movimentação, câmera e
## controles.
##
## Não faz parte do mundo do jogo, que será montado à mão no editor (RF03.5). Aqui a sala é
## montada por código para ser fácil de mudar durante o ajuste. O chão tem uma grade de
## 1 m para dar para medir distâncias a olho.

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")

## Tamanho da sala, em metros.
const SIZE_M := Vector2(40.0, 24.0)
const WALL_THICKNESS_M: float = 1.0
const LABEL_FONT_SIZE: int = 12


func _ready() -> void:
	_build_walls()
	_build_obstacles()
	var player := PLAYER_SCENE.instantiate() as Player
	player.position = SIZE_M * 0.5 * GameConfig.PX_PER_M
	add_child(player)
	var camera := FollowCamera.new()
	camera.target = player
	add_child(camera)
	var hud := DebugHud.new()
	hud.player = player
	add_child(hud)
	GameLog.info("arena", "Sala de testes da etapa 1 carregada.")


## Chão e grade. Desenhados uma vez: a engine guarda o resultado. O(l), com l o número de
## linhas da grade (66 nesta sala).
func _draw() -> void:
	var size_px := SIZE_M * GameConfig.PX_PER_M
	draw_rect(Rect2(Vector2.ZERO, size_px), Palette.FLOOR)
	for column: int in int(SIZE_M.x) + 1:
		var x := column * GameConfig.PX_PER_M
		draw_line(Vector2(x, 0.0), Vector2(x, size_px.y), Palette.FLOOR_GRID, 1.0)
	for row: int in int(SIZE_M.y) + 1:
		var y := row * GameConfig.PX_PER_M
		draw_line(Vector2(0.0, y), Vector2(size_px.x, y), Palette.FLOOR_GRID, 1.0)


func _build_walls() -> void:
	var half_wall := WALL_THICKNESS_M * 0.5
	# Paredes de fora.
	_add_wall(Vector2(SIZE_M.x * 0.5, -half_wall), Vector2(SIZE_M.x + 2.0, WALL_THICKNESS_M))
	_add_wall(
		Vector2(SIZE_M.x * 0.5, SIZE_M.y + half_wall), Vector2(SIZE_M.x + 2.0, WALL_THICKNESS_M)
	)
	_add_wall(Vector2(-half_wall, SIZE_M.y * 0.5), Vector2(WALL_THICKNESS_M, SIZE_M.y))
	_add_wall(Vector2(SIZE_M.x + half_wall, SIZE_M.y * 0.5), Vector2(WALL_THICKNESS_M, SIZE_M.y))
	# Paredes de dentro, para testar deslizar e contornar.
	_add_wall(Vector2(20.0, 18.0), Vector2(6.0, 1.0))
	_add_wall(Vector2(8.0, 5.0), Vector2(1.0, 4.0))
	_add_wall(Vector2(32.0, 19.0), Vector2(1.0, 4.0))


func _build_obstacles() -> void:
	_add_obstacle(
		MovementTuning.Traversal.VAULT,
		Vector2(13.0, 12.0),
		Vector2(0.6, 5.0),
		Palette.OBSTACLE_VAULT,
		"Mureta\ncorra contra ela\npara pular"
	)
	_add_obstacle(
		MovementTuning.Traversal.CRAWL,
		Vector2(20.0, 6.0),
		Vector2(5.0, 0.8),
		Palette.OBSTACLE_CRAWL,
		"Passagem baixa: ande contra ela para passar por baixo"
	)
	_add_obstacle(
		MovementTuning.Traversal.CLIMB,
		Vector2(27.0, 12.0),
		Vector2(0.8, 5.0),
		Palette.OBSTACLE_CLIMB,
		"Borda\nsegure a direção\npara escalar"
	)


func _add_wall(center_m: Vector2, size_m: Vector2) -> void:
	var wall := StaticBody2D.new()
	wall.position = center_m * GameConfig.PX_PER_M
	var rectangle := RectangleShape2D.new()
	rectangle.size = size_m * GameConfig.PX_PER_M
	var collision := CollisionShape2D.new()
	collision.shape = rectangle
	wall.add_child(collision)
	wall.add_child(_rect_visual(size_m, Palette.WALL, Color(0.0, 0.0, 0.0, 0.0)))
	add_child(wall)


func _add_obstacle(
	kind: MovementTuning.Traversal, center_m: Vector2, size_m: Vector2, color: Color, text: String
) -> void:
	var obstacle := TraversalObstacle.new()
	obstacle.kind = kind
	obstacle.size_m = size_m
	obstacle.position = center_m * GameConfig.PX_PER_M
	obstacle.add_child(_rect_visual(size_m, color, Palette.TEXT))
	add_child(obstacle)
	# O texto identifica o tipo sem depender só da cor (RV03 e RV05).
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", LABEL_FONT_SIZE)
	label.add_theme_color_override("font_color", Palette.TEXT)
	label.add_theme_color_override("font_outline_color", Palette.TEXT_OUTLINE)
	label.add_theme_constant_override("outline_size", 4)
	var offset_m := Vector2(size_m.x * 0.5 + 0.3, -size_m.y * 0.5)
	if size_m.x > size_m.y:
		offset_m = Vector2(-size_m.x * 0.5, -size_m.y * 0.5 - 0.8)
	label.position = (center_m + offset_m) * GameConfig.PX_PER_M
	add_child(label)


func _rect_visual(size_m: Vector2, color: Color, outline: Color) -> PlaceholderRect:
	var visual := PlaceholderRect.new()
	visual.size_px = size_m * GameConfig.PX_PER_M
	visual.color = color
	visual.outline = outline
	return visual
