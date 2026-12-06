class_name Party
extends Node2D
## O grupo do protagonista (CP01): até 3 companheiros, que o seguem e lutam ao lado dele.
##
## Cria os companheiros, os apresenta aos infectados como alvos e cuida do que depende do
## grupo inteiro: a separação entre eles e o ponto para se reagrupar. Não há comandos: cada
## um age sozinho (CP04).

signal companion_added(companion: Companion)
signal companion_removed(companion: Companion)

const MAX_COMPANIONS: int = 3
## Velocidade máxima com que dois do grupo, um em cima do outro, se afastam, em m/s.
const SEPARATION_SPEED: float = 2.0
## Distância atrás do protagonista em que um companheiro reaparece ao se reagrupar.
const REGROUP_DISTANCE_M: float = 1.0

## Quem o grupo segue.
var leader: Player
## Onde ficam os infectados que o grupo enfrenta. Sem ele, os companheiros só seguem.
var enemy_field: EnemyField
## Quem calcula os caminhos em volta dos obstáculos. Sem ele, vão em linha reta.
var navigator: Navigator

var _members: Array[Companion] = []


## Põe um companheiro no grupo, em `position_m`. Devolve `null` se o grupo está cheio, se
## ele já está no grupo ou se não há protagonista. O(n), com n no máximo 3.
func add_companion(data: CompanionData, position_m: Vector2) -> Companion:
	if not is_instance_valid(leader):
		GameLog.error("party", "Grupo sem protagonista: nenhum companheiro foi criado.")
		return null
	data = _valid_data(data)
	if _members.size() >= MAX_COMPANIONS:
		GameLog.warning(
			"party", "Grupo cheio (%d): %s não entrou (CP01)." % [MAX_COMPANIONS, data.display_name]
		)
		return null
	if member(data.id) != null:
		GameLog.warning("party", "%s já está no grupo." % data.display_name)
		return null
	var companion := Companion.new()
	companion.setup(data, self, _members.size())
	companion.position = position_m * GameConfig.PX_PER_M
	_members.append(companion)
	add_child(companion)
	if enemy_field != null:
		enemy_field.add_target(companion)
	companion_added.emit(companion)
	return companion


## Tira um companheiro do grupo (por exemplo, por uma escolha da história). Devolve falso
## se ele não estava no grupo.
func remove_companion(id: StringName) -> bool:
	var companion := member(id)
	if companion == null:
		return false
	_members.erase(companion)
	for slot: int in _members.size():
		_members[slot].index = slot
	if enemy_field != null:
		enemy_field.remove_target(companion)
	companion_removed.emit(companion)
	companion.queue_free()
	return true


## Os companheiros do grupo. A lista é a do próprio grupo: não a altere.
func members() -> Array[Companion]:
	return _members


## O companheiro com este `id`, ou `null`.
func member(id: StringName) -> Companion:
	for companion: Companion in _members:
		if companion.data.id == id:
			return companion
	return null


## As fichas de sobrevivência do grupo: a do protagonista primeiro, depois as dos
## companheiros. O(n), com n no máximo 4.
func survivors() -> Array[Survivor]:
	var sheets: Array[Survivor] = []
	if is_instance_valid(leader) and leader.survivor != null:
		sheets.append(leader.survivor)
	for companion: Companion in _members:
		sheets.append(companion.survivor)
	return sheets


## O corpo de quem tem esta ficha, ou `null`.
func body_of(survivor: Survivor) -> Combatant:
	if is_instance_valid(leader) and leader.survivor == survivor:
		return leader
	for companion: Companion in _members:
		if companion.survivor == survivor:
			return companion
	return null


func downed_count() -> int:
	var count := 0
	for companion: Companion in _members:
		if companion.is_downed():
			count += 1
	return count


## Velocidade, em m/s, com que um companheiro se afasta do protagonista e dos outros que
## estão em cima dele. O(n), com n no máximo 4.
func separation(companion: Companion) -> Vector2:
	var own_m := companion.position_m()
	var own_radius := companion.body_radius_m()
	var push := _push_from(own_m, own_radius, leader.position_m(), leader.body_radius_m(), 0.0)
	for other: Companion in _members:
		if other == companion or other.is_downed():
			continue
		push += _push_from(
			own_m, own_radius, other.position_m(), other.body_radius_m(), float(companion.index)
		)
	return push.limit_length(1.0) * SEPARATION_SPEED


## Onde um companheiro reaparece ao se reagrupar, em metros: logo atrás do protagonista
## ou, se ali há um obstáculo, em cima dele.
func regroup_point() -> Vector2:
	var leader_m := leader.position_m()
	var point := leader_m - leader.facing * REGROUP_DISTANCE_M
	if navigator == null or not navigator.is_ready():
		return point
	var cell := navigator.grid.index_at(point)
	if cell < 0 or navigator.grid.is_blocked(cell):
		return leader_m
	return point


func _push_from(
	own_m: Vector2, own_radius: float, other_m: Vector2, other_radius: float, tie_break: float
) -> Vector2:
	var min_distance := own_radius + other_radius
	var away := own_m - other_m
	var distance := away.length()
	if distance >= min_distance:
		return Vector2.ZERO
	if distance < 0.001:
		# Exatamente no mesmo ponto: cada um sai para um lado fixo.
		return Vector2.from_angle(tie_break * 2.4 + 0.7)
	return away / distance * (1.0 - distance / min_distance)


# Dados ausentes ou com valores impossíveis não derrubam o jogo: vale o companheiro
# padrão, e o problema fica registrado.
func _valid_data(data: CompanionData) -> CompanionData:
	if data == null:
		GameLog.error("party", "Companheiro sem dados. Usando os valores padrão.")
		return CompanionData.new()
	var problems := data.validate()
	if problems.is_empty():
		return data
	GameLog.error(
		"party",
		(
			"Companheiro inválido: %s (%s). Usando os valores padrão."
			% [data.display_name, ", ".join(problems)]
		)
	)
	return CompanionData.new()
