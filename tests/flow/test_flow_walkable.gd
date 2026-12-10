extends FlowCase
## Todo lugar se percorre a pé: cada entrada fica num ponto livre, e cada interação, saída e
## área do roteiro ligada pode ser alcançada de alguma entrada. O mapa é montado como o dos
## infectados, mas do tamanho do protagonista e com os obstáculos que ele atravessa (pular,
## passar por baixo, escalar) e os móveis que ele empurra contados como passagem.

const CELL_M: float = 0.25
## O centro de uma célula fica até meia diagonal do ponto que ela cobre.
const CELL_SLACK_M: float = 0.2
## Um pouco menos que o raio do protagonista, para a grade não fechar um vão justo.
const BODY_SLACK_M: float = 0.03
## Portas que o roteiro abre (contam como passagem): a dos fundos da farmácia abre quando
## os saqueadores fogem.
const SCRIPTED_DOORS: Dictionary = {&"farmacia": ["Moveis/PortaDosFundos"]}


func test_every_place_can_be_walked() -> void:
	for place: StringName in Places.SCENES:
		Session.start_new(0, false)
		var level := open_level(load(Places.path_of(place)) as PackedScene)
		await frames(Navigator.BUILD_DELAY_FRAMES + 3)
		var problems := _walk_problems(level, SCRIPTED_DOORS.get(place, []) as Array)
		for problem: String in problems:
			print("  [%s] %s" % [place, problem])
		assert_true(problems.is_empty(), "%s: %d pontos fora do alcance" % [place, problems.size()])
		level.queue_free()
		await frames(2)


func _walk_problems(level: GameLevel, doors: Array) -> PackedStringArray:
	var problems := PackedStringArray()
	var grid := _player_grid(level, doors)
	# Tudo parte de onde o protagonista começa: uma entrada que só alcança um pedaço do
	# lugar (o quarto com a porta tampada) não pode esconder o pedaço que ficou isolado.
	var start := grid.index_at(level.player.position_m())
	if start < 0 or grid.is_blocked(start):
		problems.append("o protagonista começa dentro de um obstáculo")
		return problems
	var field := FlowField.new(grid, PackedInt32Array([start]))
	for node: Node in level.find_children("*", "EntryPoint", true, false):
		var entry := node as EntryPoint
		var cell := grid.index_at(entry.position_m())
		if cell < 0 or grid.is_blocked(cell):
			problems.append("entrada '%s' dentro de um obstáculo" % entry.entry_id)
		elif field.distance_at(cell) < 0:
			problems.append("entrada '%s' isolada do começo" % entry.entry_id)
	for node: Node in level.find_children("*", "Interactable", true, false):
		var spot := node as Interactable
		# Desligada, a interação ainda não existe para o jogador (o ônibus que não chegou).
		if not spot.enabled or _belongs_to_group(level, spot):
			continue
		var at := spot.global_position / GameConfig.PX_PER_M
		var reach := spot.reach_m + CELL_SLACK_M
		if not _reaches(
			grid, field, Rect2(at - Vector2.ONE * reach, Vector2.ONE * reach * 2.0), at, reach
		):
			problems.append(
				"%s '%s' (%s) em %s" % [spot.get_class(), spot.prompt, _path(level, spot), at]
			)
	for node: Node in level.find_children("*", "TriggerZone", true, false):
		var zone := node as TriggerZone
		if not zone.armed or zone.has_fired():
			continue
		var center := zone.global_position / GameConfig.PX_PER_M
		var rect := Rect2(center - zone.size_m * 0.5, zone.size_m).grow(CELL_SLACK_M)
		if not _reaches(grid, field, rect, center, INF):
			problems.append("área '%s' em %s" % [_path(level, zone), center])
	return problems


# O mapa de onde o protagonista cabe, consultando a física do lugar. O(n) nas células.
func _player_grid(level: GameLevel, doors: Array) -> NavGrid:
	var width := ceili(level.size_m.x / CELL_M)
	var height := ceili(level.size_m.y / CELL_M)
	var grid := NavGrid.new(Vector2.ZERO, width, height, CELL_M)
	var probe_shape := CircleShape2D.new()
	probe_shape.radius = GameConfig.to_px(level.player.body_radius_m() - BODY_SLACK_M)
	var probe := PhysicsShapeQueryParameters2D.new()
	probe.shape = probe_shape
	probe.collision_mask = PhysicsLayers.WORLD
	var passable: Array[RID] = []
	for node: Node in level.find_children("*", "TraversalObstacle", true, false):
		passable.append((node as CollisionObject2D).get_rid())
	for node: Node in level.find_children("*", "PushableFurniture", true, false):
		passable.append((node as CollisionObject2D).get_rid())
	for door_path: String in doors:
		passable.append((level.get_node(door_path) as CollisionObject2D).get_rid())
	probe.exclude = passable
	var space := level.get_world_2d().direct_space_state
	for index: int in grid.cell_count():
		probe.transform = Transform2D(0.0, grid.center_of(index) * GameConfig.PX_PER_M)
		if not space.intersect_shape(probe, 1).is_empty():
			grid.set_blocked(index, true)
	return grid


# Alguma célula alcançada dentro de `rect` (e a até `reach` de `at`)?
func _reaches(grid: NavGrid, field: FlowField, rect: Rect2, at: Vector2, reach: float) -> bool:
	var y := rect.position.y
	while y <= rect.end.y:
		var x := rect.position.x
		while x <= rect.end.x:
			var point := Vector2(x, y)
			var cell := grid.index_at(point)
			if cell >= 0 and field.distance_at(cell) >= 0:
				if reach == INF or grid.center_of(cell).distance_to(at) <= reach:
					return true
			x += grid.cell_size * 0.5
		y += grid.cell_size * 0.5
	return false


func _belongs_to_group(level: GameLevel, node: Node) -> bool:
	if level.player != null and level.player.is_ancestor_of(node):
		return true
	return node.get_parent() is Companion


func _path(level: GameLevel, node: Node) -> String:
	return String(level.get_path_to(node))
