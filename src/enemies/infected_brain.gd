class_name InfectedBrain
extends RefCounted
## Comportamento base de um infectado (RF07.6 e CB02): vaga, investiga barulhos, persegue
## quem vê e ataca.
##
## Regra pura, sem nó. O nó `Infected` informa a posição, se o alvo está à vista e os
## barulhos ouvidos, e executa o movimento que este modelo pede. Unidades: metros e
## segundos.

enum State { WANDER, INVESTIGATE, CHASE, WINDUP, LUNGE, RECOVER, DOWNED, DEAD }
enum Event { NONE, WINDUP_STARTED, STRIKE, GOT_UP }
enum HitResult { IGNORED, HURT, KNOCKED_DOWN, KILLED }

## Distância em que um destino conta como alcançado.
const ARRIVE_DISTANCE: float = 0.2
## Folga para erro de arredondamento ao somar passos de física.
const EPSILON: float = 0.000001
const WANDER_PAUSE_MIN: float = 1.0
const WANDER_PAUSE_MAX: float = 3.0
const WANDER_WALK_LIMIT: float = 4.0
## Tempo máximo tentando chegar à origem de um barulho, para não ficar preso num lugar
## sem caminho.
const INVESTIGATE_LIMIT: float = 20.0

var state: State = State.WANDER
var health: HealthModel
## Para onde ele está virado (vetor unitário). O cone de visão sai daqui.
var facing: Vector2 = Vector2.DOWN
## Velocidade que ele quer ter enquanto vaga, investiga ou persegue, em m/s, em linha reta
## até `destination`. Quem move o corpo pode trocar a direção para contornar obstáculos.
var wish_velocity: Vector2 = Vector2.ZERO
## Para onde ele está indo. Só vale enquanto `wish_velocity` não é zero.
var destination: Vector2 = Vector2.ZERO
## Direção do ataque em curso, travada no começo da preparação.
var attack_direction: Vector2 = Vector2.DOWN

var _data: InfectedData
var _rng: RandomNumberGenerator
var _home: Vector2 = Vector2.ZERO
var _wander_target: Vector2 = Vector2.ZERO
var _wander_time: float = 0.0
var _walking: bool = false
var _last_seen: Vector2 = Vector2.ZERO
var _unseen_time: float = 0.0
var _sees_target: bool = false
var _noise_origin: Vector2 = Vector2.ZERO
var _search_time: float = 0.0
var _elapsed: float = 0.0
var _slide_left: float = 0.0
var _slide_speed: float = 0.0
var _slide_direction: Vector2 = Vector2.ZERO


func _init(infected_data: InfectedData, home: Vector2, rng: RandomNumberGenerator) -> void:
	_data = infected_data
	_home = home
	_rng = rng
	health = HealthModel.new(_data.max_health)
	_wander_time = rng.randf_range(0.0, WANDER_PAUSE_MAX)


func data() -> InfectedData:
	return _data


func is_dead() -> bool:
	return state == State.DEAD


func is_downed() -> bool:
	return state == State.DOWNED


## Verdadeiro enquanto ele sabe de um alvo: perseguindo ou no meio de um ataque.
func is_hunting() -> bool:
	return (
		state == State.CHASE
		or state == State.WINDUP
		or state == State.LUNGE
		or state == State.RECOVER
	)


## Muda o ponto em volta do qual ele vaga. As hordas usam isto para andar juntas.
func set_home(home: Vector2) -> void:
	_home = home


## Quanto da preparação do ataque já passou, de 0 a 1 (para o aviso visual).
func windup_ratio() -> float:
	if state != State.WINDUP:
		return 0.0
	return clampf(_elapsed / _data.attack_windup, 0.0, 1.0)


## Diz se o alvo está dentro do alcance dos sentidos, sem contar paredes no caminho; quem
## chama confere a linha de visão só quando isto é verdadeiro. Vagando, vale o cone de
## visão; perseguindo, ele enxerga em volta. O(1).
func notices(position: Vector2, target: Vector2) -> bool:
	var to_target := target - position
	var distance := to_target.length()
	if distance <= _data.sense_radius:
		return true
	if distance > _data.vision_range:
		return false
	if state != State.WANDER and state != State.INVESTIGATE:
		return true
	return absf(facing.angle_to(to_target)) <= deg_to_rad(_data.vision_cone_degrees) * 0.5


## Avisa um barulho ouvido, com origem em `origin` (SB01). Vagando, ele vai investigar.
## Perseguindo, o barulho conta como pista: zera o tempo de silêncio e, se o alvo não está
## à vista, vira o novo lugar a procurar (RF07.6). O(1).
func hear(origin: Vector2) -> void:
	match state:
		State.DEAD:
			return
		State.WANDER, State.INVESTIGATE:
			_noise_origin = origin
			_search_time = 0.0
			_enter(State.INVESTIGATE)
		_:
			_unseen_time = 0.0
			if not _sees_target:
				_last_seen = origin


## Avança o comportamento em `delta` segundos. `target_visible` diz se o alvo está à vista
## agora, e `target` só é usado nesse caso. Devolve o que aconteceu neste passo. O(1).
func tick(delta: float, position: Vector2, target: Vector2, target_visible: bool) -> Event:
	_sees_target = target_visible
	match state:
		State.WANDER:
			if target_visible:
				_start_chase(target)
			else:
				_tick_wander(delta, position)
		State.INVESTIGATE:
			if target_visible:
				_start_chase(target)
			else:
				_tick_investigate(delta, position)
		State.CHASE:
			return _tick_chase(delta, position, target, target_visible)
		State.WINDUP:
			_elapsed += delta
			if _elapsed + EPSILON >= _data.attack_windup:
				_start_slide(State.LUNGE, attack_direction, _data.lunge_distance, _data.lunge_time)
		State.LUNGE:
			_elapsed += delta
			if _elapsed + EPSILON >= _data.lunge_time:
				_enter(State.RECOVER)
				return Event.STRIKE
		State.RECOVER:
			_elapsed += delta
			if _elapsed + EPSILON >= _data.attack_recovery:
				_enter(State.CHASE)
		State.DOWNED:
			_elapsed += delta
			if _elapsed + EPSILON >= _data.downed_time:
				_enter(State.CHASE)
				return Event.GOT_UP
	return Event.NONE


## Deslocamento deste passo, em metros, no bote do ataque e no deslize de quem foi
## empurrado. O último passo é encurtado para a distância total ser exata. O(1).
func advance_slide(delta: float) -> Vector2:
	if _slide_left <= 0.0 or (state != State.LUNGE and state != State.DOWNED):
		return Vector2.ZERO
	var step_length := minf(_slide_speed * delta, _slide_left)
	_slide_left -= step_length
	return _slide_direction * step_length


## Dados do ataque deste infectado, para conferir quem foi atingido no fim do bote.
func attack_hit(position: Vector2) -> HitInfo:
	var hit := HitInfo.new()
	hit.origin = position
	hit.direction = attack_direction
	hit.reach = _data.attack_reach
	hit.arc = deg_to_rad(_data.attack_arc_degrees)
	hit.damage = _data.attack_damage
	return hit


## Aplica um golpe recebido. Golpe comum não o faz recuar nem interrompe o ataque dele; o
## carregado derruba e empurra; qualquer golpe em quem está no chão finaliza (CB02).
func take_hit(hit: HitInfo) -> HitResult:
	if state == State.DEAD:
		return HitResult.IGNORED
	if state == State.DOWNED:
		health.damage(health.current)
	else:
		health.damage(hit.damage)
	if health.is_dead():
		_enter(State.DEAD)
		return HitResult.KILLED
	if (hit.knocks_down or _data.falls_on_any_hit) and _data.can_be_knocked_down:
		_start_slide(State.DOWNED, hit.direction, hit.knockback, _data.knockback_time)
		_last_seen = hit.origin
		_unseen_time = 0.0
		return HitResult.KNOCKED_DOWN
	if state == State.WANDER or state == State.INVESTIGATE:
		_start_chase(hit.origin)
	return HitResult.HURT


## Dano que não é golpe: a queimadura e o choque dos fragmentos (CR01). Não derruba nem
## finaliza quem está no chão; só mata quando a vida acaba.
func take_damage(amount: float) -> HitResult:
	if state == State.DEAD or amount <= 0.0:
		return HitResult.IGNORED
	health.damage(amount)
	if health.is_dead():
		_enter(State.DEAD)
		return HitResult.KILLED
	return HitResult.HURT


func _tick_wander(delta: float, position: Vector2) -> void:
	_wander_time -= delta
	if not _walking:
		wish_velocity = Vector2.ZERO
		if _wander_time > 0.0 or _data.wander_speed <= 0.0:
			return
		var angle := _rng.randf_range(0.0, TAU)
		var distance := _rng.randf_range(0.0, _data.wander_radius)
		_wander_target = _home + Vector2.from_angle(angle) * distance
		_wander_time = WANDER_WALK_LIMIT
		_walking = true
		return
	var to_target := _wander_target - position
	if to_target.length() <= ARRIVE_DISTANCE or _wander_time <= 0.0:
		_walking = false
		_wander_time = _rng.randf_range(WANDER_PAUSE_MIN, WANDER_PAUSE_MAX)
		wish_velocity = Vector2.ZERO
		return
	facing = to_target.normalized()
	wish_velocity = facing * _data.wander_speed
	destination = _wander_target


# Vai até a origem do barulho, fica um tempo procurando e volta a vagar ali mesmo.
func _tick_investigate(delta: float, position: Vector2) -> void:
	_search_time += delta
	if _search_time >= INVESTIGATE_LIMIT:
		_give_up(position)
		return
	var to_noise := _noise_origin - position
	var distance := to_noise.length()
	if distance > ARRIVE_DISTANCE:
		facing = to_noise / distance
		wish_velocity = facing * _data.investigate_speed
		destination = _noise_origin
		_elapsed = 0.0
		return
	wish_velocity = Vector2.ZERO
	_elapsed += delta
	if _elapsed >= _data.investigate_time:
		_give_up(position)


func _tick_chase(delta: float, position: Vector2, target: Vector2, target_visible: bool) -> Event:
	if target_visible:
		_last_seen = target
		_unseen_time = 0.0
	else:
		_unseen_time += delta
		if _unseen_time >= _data.lose_target_time:
			_give_up(position)
			return Event.NONE
	var to_goal := _last_seen - position
	var distance := to_goal.length()
	if distance > ARRIVE_DISTANCE:
		facing = to_goal / distance
	if target_visible and distance <= _data.attack_range:
		attack_direction = facing
		_enter(State.WINDUP)
		return Event.WINDUP_STARTED
	if distance > ARRIVE_DISTANCE:
		wish_velocity = facing * _data.chase_speed
		destination = _last_seen
	else:
		wish_velocity = Vector2.ZERO
	return Event.NONE


# Desiste e passa a vagar em volta de onde parou (RF07.6).
func _give_up(position: Vector2) -> void:
	_home = position
	_walking = false
	_wander_time = _rng.randf_range(WANDER_PAUSE_MIN, WANDER_PAUSE_MAX)
	_enter(State.WANDER)


func _start_chase(target: Vector2) -> void:
	_last_seen = target
	_unseen_time = 0.0
	_enter(State.CHASE)


func _start_slide(next: State, direction: Vector2, distance: float, time: float) -> void:
	_enter(next)
	_slide_direction = direction.normalized()
	_slide_left = maxf(distance, 0.0)
	_slide_speed = _slide_left / maxf(time, EPSILON)


func _enter(next: State) -> void:
	state = next
	_elapsed = 0.0
	_slide_left = 0.0
	wish_velocity = Vector2.ZERO
