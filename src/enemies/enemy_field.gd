class_name EnemyField
extends Node2D
## Guarda os infectados de uma área: cria, reaproveita e acha quem está perto.
##
## Os infectados ficam numa grade espacial (CD05), para o golpe do jogador, a assistência
## de mira, o barulho e a separação entre vizinhos olharem só quem está por perto. Os nós
## são reaproveitados em vez de recriados (CD07). Aqui também ficam as hordas (RF07.7): um
## alerta de um membro vale para o grupo, e todos seguem o mesmo campo de fluxo do
## `Navigator` (CD13). As medidas da interface são em metros.

signal enemy_died(infected: Infected)
## Emitido quando o último infectado vivo morre.
signal cleared

const CELL_SIZE_M: float = 2.0
## Maior raio de corpo de um infectado, para as buscas não deixarem ninguém de fora.
const MAX_BODY_RADIUS_M: float = 0.8
## Velocidade máxima com que vizinhos sobrepostos se afastam, em m/s.
const SEPARATION_SPEED: float = 2.5
## Intervalo, em segundos, entre duas trocas do ponto em volta do qual uma horda vaga.
const ROAM_INTERVAL_MIN: float = 6.0
const ROAM_INTERVAL_MAX: float = 10.0
## Distância máxima, em metros, entre um ponto e o seguinte.
const ROAM_STEP: float = 5.0
const SPAWN_TRIES: int = 8

## Quem calcula os caminhos em volta dos obstáculos. Sem ele, os infectados vão em linha
## reta.
var navigator: Navigator
## Multiplica a chance de um golpe deixar ferimento (SB05). Zero desliga os ferimentos
## por sorteio, para testes que conferem números exatos.
var injury_scale: float = 1.0

var _grid: SpatialGrid = SpatialGrid.new(CELL_SIZE_M)
var _slots: Array[Infected] = []
var _free_slots: PackedInt32Array = PackedInt32Array()
var _alive: int = 0
var _query: PackedInt32Array = PackedInt32Array()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _hordes: Dictionary = {}
var _next_horde_id: int = 0
var _heard_hordes: Dictionary = {}
var _targets: Array[Combatant] = []


## Define a semente dos sorteios do comportamento, para resultados repetíveis nos testes.
func set_seed(value: int) -> void:
	_rng.seed = value


func alive_count() -> int:
	return _alive


## Onde estão, em pixels do mundo, os infectados que sabem de um alvo agora; o tamanho da
## lista é quantos são. O(n); o HUD chama isto 10 vezes por segundo, não a cada quadro,
## para saber se há combate e para o alerta de ameaça (UI01).
func hunting_positions() -> PackedVector2Array:
	var positions := PackedVector2Array()
	for infected: Infected in _slots:
		if _grid.has(infected.slot) and infected.brain.is_hunting():
			positions.append(infected.global_position)
	return positions


## Põe alguém na lista de quem os infectados perseguem: o protagonista e os companheiros.
## Quem sai de cena sai da lista sozinho. O(n) na lista, que tem no máximo 4 nomes.
func add_target(combatant: Combatant) -> void:
	if combatant == null or _targets.has(combatant):
		return
	_targets.append(combatant)
	combatant.tree_exiting.connect(remove_target.bind(combatant), CONNECT_ONE_SHOT)


func remove_target(combatant: Combatant) -> void:
	_targets.erase(combatant)


## Quem os infectados podem perseguir. A lista é a do próprio campo: não a altere.
func targets() -> Array[Combatant]:
	return _targets


## Passa a ouvir os barulhos de `bus` (SB01).
func listen_to(bus: NoiseBus) -> void:
	bus.noise_made.connect(hear)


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


## Põe em jogo uma horda de `count` infectados em volta de `center_m`, espalhados em até
## `spread_m`. O tamanho é limitado a 50 (RF07.7). O(count).
func spawn_horde(data: InfectedData, center_m: Vector2, count: int, spread_m: float) -> Horde:
	if count > Horde.MAX_SIZE:
		GameLog.warning(
			"enemies", "Horda de %d pedida; o limite é %d (RF07.7)." % [count, Horde.MAX_SIZE]
		)
		count = Horde.MAX_SIZE
	var horde := Horde.new()
	horde.id = _next_horde_id
	_next_horde_id += 1
	horde.anchor = center_m
	horde.spread = maxf(spread_m, 0.5)
	horde.roam_left = _rng.randf_range(ROAM_INTERVAL_MIN, ROAM_INTERVAL_MAX)
	_hordes[horde.id] = horde
	for _member: int in count:
		var infected := spawn(data, _free_point_near(center_m, horde.spread))
		infected.horde_id = horde.id
		horde.members.append(infected.slot)
	return horde


## Guarda um infectado de volta na reserva. O(1).
func release(infected: Infected) -> void:
	if not infected.active:
		return
	if _grid.has(infected.slot):
		_grid.remove(infected.slot)
		_alive -= 1
		_leave_horde(infected)
	infected.deactivate()
	_free_slots.append(infected.slot)


## Chamado pelo infectado quando ele morre: ele sai das buscas na hora, mas o corpo só
## volta para a reserva depois de sumir da tela.
func on_killed(infected: Infected) -> void:
	if not _grid.has(infected.slot):
		return
	_grid.remove(infected.slot)
	_alive -= 1
	_leave_horde(infected)
	enemy_died.emit(infected)
	if _alive == 0:
		cleared.emit()


## Um barulho em `origin_m`, ouvido até `radius_m` (SB01): os infectados dentro do raio
## vão até a origem, e a horda de cada um vai junto. O(c + k), mais os membros das hordas
## alertadas.
func hear(origin_m: Vector2, radius_m: float) -> void:
	if radius_m <= 0.0:
		return
	_query.clear()
	_grid.query_circle(origin_m, radius_m, _query)
	_heard_hordes.clear()
	for slot: int in _query:
		var infected := _slots[slot]
		if infected.horde_id >= 0:
			_heard_hordes[infected.horde_id] = true
		else:
			infected.brain.hear(origin_m)
	for horde_id: int in _heard_hordes:
		alert_horde(horde_id, origin_m)


## Avisa todos os membros de uma horda sobre um ponto de interesse: um barulho ou o lugar
## onde um deles viu o alvo. É o que faz a horda se mover junta. O(m) nos membros.
func alert_horde(horde_id: int, origin_m: Vector2) -> void:
	var horde: Horde = _hordes.get(horde_id)
	if horde == null:
		return
	for slot: int in horde.members:
		_slots[slot].brain.hear(origin_m)


## Direção para ir de `from_m` a `to_m` contornando os obstáculos, ou zero para seguir em
## linha reta. Todos os que vão para o mesmo destino usam o mesmo campo de fluxo (CD13).
func steer(from_m: Vector2, to_m: Vector2) -> Vector2:
	if navigator == null:
		return Vector2.ZERO
	return navigator.direction(from_m, to_m)


## Diz se um infectado chega em linha reta a `to_m` sem esbarrar no cenário.
func path_is_clear(infected: Infected, to_m: Vector2) -> bool:
	if navigator == null:
		return true
	return navigator.path_is_clear(
		infected.global_position,
		to_m * GameConfig.PX_PER_M,
		GameConfig.to_px(infected.data.body_radius) * 0.8
	)


## Aplica um golpe do jogador a todos os infectados dentro do arco e devolve quantos
## foram atingidos; quem foi atingido entra em `struck`, se ela for dada. O(c + k): as
## células cobertas pelo alcance e os infectados nelas.
func strike(hit: HitInfo, struck: Array[Infected] = []) -> int:
	_query.clear()
	_grid.query_circle(hit.origin, hit.reach + MAX_BODY_RADIUS_M, _query)
	var hits := 0
	for slot: int in _query:
		var infected := _slots[slot]
		if not hit.covers(infected.position_m(), infected.data.body_radius):
			continue
		if infected.take_hit(hit):
			hits += 1
			struck.append(infected)
	return hits


## Põe em `found` os infectados vivos a até `radius_m` de `center_m`, sem `except`. A
## assistência de mira (MV12) e os pulsos dos fragmentos (CR01) usam esta busca. O(c + k).
func infected_near(
	center_m: Vector2, radius_m: float, found: Array[Infected], except: Infected = null
) -> void:
	_query.clear()
	_grid.query_circle(center_m, radius_m + MAX_BODY_RADIUS_M, _query)
	for slot: int in _query:
		var infected := _slots[slot]
		if infected == except or not infected.is_affectable():
			continue
		var reach := radius_m + infected.data.body_radius
		if infected.position_m().distance_squared_to(center_m) <= reach * reach:
			found.append(infected)


## Aplica o ataque de um infectado a todos os alvos dentro do arco. Devolve verdadeiro se
## tirou vida de alguém. O(n) nos alvos, que são no máximo 4.
func strike_targets(hit: HitInfo) -> bool:
	var landed := false
	for combatant: Combatant in _targets:
		if not is_instance_valid(combatant) or not combatant.can_be_targeted():
			continue
		if not hit.covers(combatant.position_m(), combatant.body_radius_m()):
			continue
		if combatant.take_hit(hit):
			landed = true
	return landed


## O infectado mais próximo de `center_m`, a até `radius_m`, que é uma ameaça para o
## grupo: está atrás de alguém ou está derrubado, esperando o golpe que finaliza. Os
## companheiros escolhem assim quem atacar (CP01). Devolve `null` se não há nenhum.
## O(c + k).
func nearest_threat(center_m: Vector2, radius_m: float) -> Infected:
	_query.clear()
	_grid.query_circle(center_m, radius_m + MAX_BODY_RADIUS_M, _query)
	var best: Infected = null
	var best_distance := INF
	for slot: int in _query:
		var infected := _slots[slot]
		if not (infected.brain.is_hunting() or infected.brain.is_downed()):
			continue
		var distance := _grid.position_of(slot).distance_to(center_m) - infected.data.body_radius
		if distance <= radius_m and distance < best_distance:
			best = infected
			best_distance = distance
	return best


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


## Atualiza a posição de cada infectado vivo na grade e o tempo de cada horda. O(n) nos
## infectados criados, mais O(h) nas hordas; cada atualização é O(1) e só mexe na grade
## quando o infectado troca de célula.
func _physics_process(delta: float) -> void:
	for infected: Infected in _slots:
		if _grid.has(infected.slot):
			_grid.put(infected.slot, infected.position_m())
	for horde: Horde in _hordes.values():
		horde.roam_left -= delta
		if horde.roam_left <= 0.0:
			_roam(horde)


# A horda escolhe um novo ponto por perto e os membros que estão vagando passam a vagar em
# volta dele. O(m) nos membros, uma vez a cada 6 a 10 segundos por horda.
func _roam(horde: Horde) -> void:
	horde.roam_left = _rng.randf_range(ROAM_INTERVAL_MIN, ROAM_INTERVAL_MAX)
	if horde.members.is_empty():
		_hordes.erase(horde.id)
		return
	horde.anchor = _free_point_near(horde.anchor, ROAM_STEP)
	for slot: int in horde.members:
		_slots[slot].brain.set_home(_free_point_near(horde.anchor, horde.spread))


# Sorteia um ponto a até `radius_m` de `center_m` que não caia dentro de um obstáculo.
# Sem mapa de caminhos, qualquer ponto serve. Se nenhuma tentativa der certo, fica o
# centro.
func _free_point_near(center_m: Vector2, radius_m: float) -> Vector2:
	for _try: int in SPAWN_TRIES:
		var offset := (
			Vector2.from_angle(_rng.randf_range(0.0, TAU)) * _rng.randf_range(0.0, radius_m)
		)
		var point := center_m + offset
		if navigator == null or not navigator.is_ready():
			return point
		var cell := navigator.grid.index_at(point)
		if cell >= 0 and not navigator.grid.is_blocked(cell):
			return point
	return center_m


func _leave_horde(infected: Infected) -> void:
	if infected.horde_id < 0:
		return
	var horde: Horde = _hordes.get(infected.horde_id)
	if horde != null:
		horde.remove_member(infected.slot)
	infected.horde_id = -1
