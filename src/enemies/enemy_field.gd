class_name EnemyField
extends Node2D
## Guarda os infectados de uma área: cria, reaproveita e acha quem está perto.
##
## Os infectados ficam numa grade espacial (CD05), para o golpe do jogador, a assistência
## de mira e a separação entre vizinhos olharem só quem está por perto. Os nós são
## reaproveitados em vez de recriados (CD07). As medidas da interface são em metros.

signal enemy_died(infected: Infected)
## Emitido quando o último infectado vivo morre.
signal cleared

const CELL_SIZE_M: float = 2.0
## Maior raio de corpo de um infectado, para as buscas não deixarem ninguém de fora.
const MAX_BODY_RADIUS_M: float = 0.8
## Velocidade máxima com que vizinhos sobrepostos se afastam, em m/s.
const SEPARATION_SPEED: float = 2.5

## Quem os infectados perseguem. Na etapa 4, os companheiros também entram como alvo.
var target: Player

var _grid: SpatialGrid = SpatialGrid.new(CELL_SIZE_M)
var _slots: Array[Infected] = []
var _free_slots: PackedInt32Array = PackedInt32Array()
var _alive: int = 0
var _query: PackedInt32Array = PackedInt32Array()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


## Define a semente dos sorteios do comportamento, para resultados repetíveis nos testes.
func set_seed(value: int) -> void:
	_rng.seed = value


func alive_count() -> int:
	return _alive


## Põe em jogo um infectado do tipo `data`, em `position_m`. Reaproveita um nó guardado,
## se houver. O(1).
func spawn(data: InfectedData, position_m: Vector2) -> Infected:
	data = _valid_data(data)
	var infected: Infected
	if _free_slots.is_empty():
		infected = Infected.new()
		infected.field = self
		infected.slot = _slots.size()
		_slots.append(infected)
		add_child(infected)
	else:
		var last := _free_slots.size() - 1
		infected = _slots[_free_slots[last]]
		_free_slots.remove_at(last)
	var brain_rng := RandomNumberGenerator.new()
	brain_rng.seed = _rng.randi()
	infected.activate(data, position_m, brain_rng)
	_grid.put(infected.slot, position_m)
	_alive += 1
	return infected


## Guarda um infectado de volta na reserva. O(1).
func release(infected: Infected) -> void:
	if not infected.active:
		return
	if _grid.has(infected.slot):
		_grid.remove(infected.slot)
		_alive -= 1
	infected.deactivate()
	_free_slots.append(infected.slot)


## Chamado pelo infectado quando ele morre: ele sai das buscas na hora, mas o corpo só
## volta para a reserva depois de sumir da tela.
func on_killed(infected: Infected) -> void:
	if not _grid.has(infected.slot):
		return
	_grid.remove(infected.slot)
	_alive -= 1
	enemy_died.emit(infected)
	if _alive == 0:
		cleared.emit()


## Aplica um golpe do jogador a todos os infectados dentro do arco e devolve quantos
## foram atingidos. O(c + k): as células cobertas pelo alcance e os infectados nelas.
func strike(hit: HitInfo) -> int:
	_query.clear()
	_grid.query_circle(hit.origin, hit.reach + MAX_BODY_RADIUS_M, _query)
	var hits := 0
	for slot: int in _query:
		var infected := _slots[slot]
		if not hit.covers(infected.position_m(), infected.data.body_radius):
			continue
		if infected.take_hit(hit):
			hits += 1
	return hits


## Aplica o ataque de um infectado ao alvo. Devolve verdadeiro se tirou vida. O(1).
func strike_target(hit: HitInfo) -> bool:
	if not has_live_target():
		return false
	if not hit.covers(target.position_m(), target.body_radius_m()):
		return false
	return target.take_hit(hit)


## Falso também quando o alvo já foi liberado da memória (troca de cena).
func has_live_target() -> bool:
	return is_instance_valid(target) and not target.is_dead()


## Posição do alvo em metros, ou zero se não há alvo.
func target_position_m() -> Vector2:
	if not is_instance_valid(target):
		return Vector2.ZERO
	return target.position_m()


## Posições dos infectados vivos a até `radius_m` de `center_m`, para a assistência de
## mira (MV12). O(c + k).
func positions_near(center_m: Vector2, radius_m: float) -> PackedVector2Array:
	_query.clear()
	_grid.query_circle(center_m, radius_m, _query)
	var positions := PackedVector2Array()
	for slot: int in _query:
		positions.append(_grid.position_of(slot))
	return positions


## Velocidade, em m/s, com que um infectado se afasta dos vizinhos que estão em cima dele,
## para o grupo não virar um ponto só. O(c + k).
func separation(infected: Infected) -> Vector2:
	var position_m := infected.position_m()
	var own_radius := infected.data.body_radius
	_query.clear()
	_grid.query_circle(position_m, own_radius + MAX_BODY_RADIUS_M, _query)
	var push := Vector2.ZERO
	for slot: int in _query:
		if slot == infected.slot:
			continue
		var other := _slots[slot]
		var min_distance := own_radius + other.data.body_radius
		var away := position_m - _grid.position_of(slot)
		var distance := away.length()
		if distance >= min_distance:
			continue
		if distance < 0.001:
			# Exatamente no mesmo ponto: cada um sai para um lado fixo, conforme o índice.
			away = Vector2.from_angle(float(infected.slot) * 2.4)
			distance = 0.0
		else:
			away /= distance
		push += away * (1.0 - distance / min_distance)
	return push.limit_length(1.0) * SEPARATION_SPEED


# Dados ausentes ou com valores impossíveis não derrubam o jogo: vale o infectado padrão,
# e o problema fica registrado.
func _valid_data(data: InfectedData) -> InfectedData:
	if data == null:
		GameLog.error("enemies", "Infectado sem dados. Usando os valores padrão.")
		return InfectedData.new()
	var problems := data.validate()
	if problems.is_empty():
		return data
	GameLog.error(
		"enemies",
		(
			"Tipo de infectado inválido: %s (%s). Usando os valores padrão."
			% [data.display_name, ", ".join(problems)]
		)
	)
	return InfectedData.new()


## Atualiza a posição de cada infectado vivo na grade. O(n) nos infectados criados; cada
## atualização é O(1) e só mexe na grade quando ele troca de célula.
func _physics_process(_delta: float) -> void:
	for infected: Infected in _slots:
		if _grid.has(infected.slot):
			_grid.put(infected.slot, infected.position_m())
