class_name Navigator
extends Node
## Caminhos dos infectados numa área: o mapa de células e os campos de fluxo (CD13).
##
## O mapa é montado uma vez, consultando a física. Para cada destino (um bloco de 1 m), o
## campo de fluxo é calculado uma vez e guardado; todos os infectados que vão para lá usam
## o mesmo campo, em vez de cada um calcular a própria rota. Um campo novo é calculado em
## fatias de no máximo `CELLS_PER_STEP` células por passo de física, para um mapa grande
## não travar um quadro (CD02); enquanto ele não fica pronto, vale o último campo pronto.

const CELL_SIZE_M: float = 0.5
## Folga em volta das paredes, para o corpo de um infectado caber no caminho.
const AGENT_RADIUS_M: float = 0.4
## Lado do bloco de destino, em células. Destinos no mesmo bloco dividem o campo.
const GOAL_BLOCK: int = 2
## Campos guardados ao mesmo tempo. O mais antigo sai quando entra um novo.
const FIELD_CACHE: int = 8
## Células da busca de um campo novo processadas por passo de física. Cerca de 1 ms num
## computador intermediário; um mapa de 40 x 24 m (3840 células) fica pronto em 2 passos.
const CELLS_PER_STEP: int = 2000
## Passos de física esperados antes de montar o mapa, para a física já conhecer o cenário.
const BUILD_DELAY_FRAMES: int = 2

## Área coberta pelo mapa, em metros.
@export var area_m: Rect2 = Rect2(0.0, 0.0, 40.0, 24.0)

var grid: NavGrid

var _fields: Dictionary = {}
var _last_field: FlowField
## Campo novo ainda em cálculo, e a chave em que ele vai ser guardado.
var _pending: FlowField
var _pending_key: int = -1
var _computed_this_step: bool = false
var _frames_until_build: int = BUILD_DELAY_FRAMES
var _cast: PhysicsShapeQueryParameters2D
var _cast_shape: CircleShape2D


func _init() -> void:
	# Roda antes dos infectados em cada passo de física.
	process_physics_priority = -10
	_cast_shape = CircleShape2D.new()
	_cast = PhysicsShapeQueryParameters2D.new()
	_cast.shape = _cast_shape
	_cast.collision_mask = PhysicsLayers.WORLD


func is_ready() -> bool:
	return grid != null


## O(CELLS_PER_STEP) por passo enquanto um campo novo é calculado, senão O(1); fora o
## passo em que o mapa é montado.
func _physics_process(_delta: float) -> void:
	_computed_this_step = false
	if grid != null:
		_advance_pending()
		return
	_frames_until_build -= 1
	if _frames_until_build <= 0:
		rebuild()


## Monta o mapa de novo, consultando a física, e descarta os campos guardados. Chamar de
## dentro de um passo de física, sempre que o cenário mudar (por exemplo, uma barricada).
## O(n) no número de células, com uma consulta de forma por célula.
func rebuild() -> void:
	var width := ceili(area_m.size.x / CELL_SIZE_M)
	var height := ceili(area_m.size.y / CELL_SIZE_M)
	var new_grid := NavGrid.new(area_m.position, width, height, CELL_SIZE_M)
	var space := _space()
	if space == null:
		return
	var probe_shape := CircleShape2D.new()
	probe_shape.radius = GameConfig.to_px(AGENT_RADIUS_M)
	var probe := PhysicsShapeQueryParameters2D.new()
	probe.shape = probe_shape
	probe.collision_mask = PhysicsLayers.WORLD
	var blocked := 0
	for index: int in new_grid.cell_count():
		probe.transform = Transform2D(0.0, new_grid.center_of(index) * GameConfig.PX_PER_M)
		if not space.intersect_shape(probe, 1).is_empty():
			new_grid.set_blocked(index, true)
			blocked += 1
	grid = new_grid
	_fields.clear()
	_last_field = null
	_pending = null
	_pending_key = -1
	GameLog.info(
		"nav", "Mapa de caminhos montado: %d células, %d bloqueadas." % [grid.cell_count(), blocked]
	)


## Direção a seguir de `from_m` para chegar a `to_m` contornando os obstáculos. Devolve
## zero quando não há o que dizer (mapa ainda não montado, destino fora da área, já no
## destino ou sem caminho); nesse caso, quem chama segue em linha reta. O(1) quando o
## campo do destino já existe. Um campo novo começa no máximo uma vez por passo e é
## calculado em fatias; até ficar pronto, vale o último campo pronto.
func direction(from_m: Vector2, to_m: Vector2) -> Vector2:
	if grid == null:
		return Vector2.ZERO
	var goal := grid.index_at(to_m)
	if goal < 0:
		return Vector2.ZERO
	@warning_ignore("integer_division")
	var block_x := (goal % grid.width) / GOAL_BLOCK
	@warning_ignore("integer_division")
	var block_y := (goal / grid.width) / GOAL_BLOCK
	var key := block_y * grid.width + block_x
	var field: FlowField = _fields.get(key)
	if field == null:
		if _pending == null and not _computed_this_step:
			_start_field(key, block_x, block_y)
		# Até o campo do destino ficar pronto, vale o último pronto.
		field = _fields.get(key, _last_field)
	if field == null:
		return Vector2.ZERO
	return field.direction_at(from_m)


## Diz se um corpo redondo, de raio `radius_px`, vai de `from_px` a `to_px` em linha reta
## sem esbarrar no cenário. Uma consulta de forma em movimento à física.
func path_is_clear(from_px: Vector2, to_px: Vector2, radius_px: float) -> bool:
	var space := _space()
	if space == null:
		return true
	_cast_shape.radius = radius_px
	_cast.transform = Transform2D(0.0, from_px)
	_cast.motion = to_px - from_px
	var fractions := space.cast_motion(_cast)
	return fractions.size() == 2 and fractions[0] >= 1.0


# Começa o campo do bloco de destino; se ele couber numa fatia, já fica pronto.
func _start_field(key: int, block_x: int, block_y: int) -> void:
	_computed_this_step = true
	var field := _compute_field(block_x, block_y)
	if field.is_complete():
		_store(key, field)
		return
	_pending = field
	_pending_key = key


# Uma fatia do campo em cálculo por passo; o passo que gasta a fatia não começa outro.
func _advance_pending() -> void:
	if _pending == null:
		return
	_computed_this_step = true
	if _pending.advance(CELLS_PER_STEP):
		_store(_pending_key, _pending)
		_pending = null
		_pending_key = -1


func _compute_field(block_x: int, block_y: int) -> FlowField:
	var goals := PackedInt32Array()
	for offset_y: int in GOAL_BLOCK:
		for offset_x: int in GOAL_BLOCK:
			var cell_x := block_x * GOAL_BLOCK + offset_x
			var cell_y := block_y * GOAL_BLOCK + offset_y
			if cell_x < grid.width and cell_y < grid.height:
				goals.append(cell_y * grid.width + cell_x)
	return FlowField.new(grid, goals, CELLS_PER_STEP)


func _store(key: int, field: FlowField) -> void:
	_last_field = field
	if _fields.size() >= FIELD_CACHE:
		# O dicionário mantém a ordem de inserção: a primeira chave é a mais antiga.
		_fields.erase(_fields.keys()[0])
	_fields[key] = field


func _space() -> PhysicsDirectSpaceState2D:
	if not is_inside_tree():
		return null
	return get_viewport().find_world_2d().direct_space_state
