class_name CompanionBrain
extends RefCounted
## Comportamento de um companheiro (CP01, CP02 e CB08): segue o protagonista, copia o modo
## de movimento dele, ataca os infectados que ameaçam o grupo e, sem vida, fica caído até
## ser levantado.
##
## Regra pura, sem nó. O nó `Companion` informa o que ele percebe (`CompanionSenses`) e
## executa o movimento que este modelo pede. Unidades: metros e segundos.

enum State { FOLLOW, ENGAGE, WINDUP, RECOVER, DOWNED }
enum Event { NONE, WINDUP_STARTED, STRIKE }
enum HitResult { IGNORED, HURT, DOWNED }

## Folga para erro de arredondamento ao somar passos de física.
const EPSILON: float = 0.000001

var state: State = State.FOLLOW
var health: HealthModel
## Para onde ele está virado (vetor unitário).
var facing: Vector2 = Vector2.DOWN
## Velocidade que ele quer ter, em m/s, em linha reta até `destination`. Quem move o corpo
## pode trocar a direção para contornar obstáculos.
var wish_velocity: Vector2 = Vector2.ZERO
## Para onde ele está indo. Só vale enquanto `wish_velocity` não é zero.
var destination: Vector2 = Vector2.ZERO
## Modo de movimento, copiado do protagonista (CP02).
var mode: MovementMode.Mode = MovementMode.Mode.RUN
## Direção do ataque em curso, travada no começo da preparação.
var attack_direction: Vector2 = Vector2.DOWN
## Multiplicadores dos ferimentos (SB05 e CP06): dano do golpe, velocidade ao seguir o
## protagonista e tempo de preparação do golpe.
var damage_scale: float = 1.0
var follow_speed_scale: float = 1.0
var windup_time_scale: float = 1.0

var _data: CompanionData
var _elapsed: float = 0.0
var _walking: bool = false
var _grace_left: float = 0.0


func _init(companion_data: CompanionData) -> void:
	_data = companion_data
	health = HealthModel.new(_data.max_health)


func data() -> CompanionData:
	return _data


func is_downed() -> bool:
	return state == State.DOWNED


## Verdadeiro enquanto ele está lutando: indo até um infectado ou no meio de um golpe.
func is_fighting() -> bool:
	return state == State.ENGAGE or state == State.WINDUP or state == State.RECOVER


## Quanto da preparação do golpe já passou, de 0 a 1 (para o aviso visual).
func windup_ratio() -> float:
	if state != State.WINDUP:
		return 0.0
	return clampf(_elapsed / _windup_time(), 0.0, 1.0)


## Avança o comportamento em `delta` segundos. Devolve o que aconteceu neste passo. O(1).
func tick(delta: float, senses: CompanionSenses) -> Event:
	_grace_left = maxf(_grace_left - delta, 0.0)
	mode = senses.leader_mode
	match state:
		State.FOLLOW:
			if senses.has_enemy:
				_enter(State.ENGAGE)
				return _tick_engage(senses)
			_tick_follow(senses)
		State.ENGAGE:
			if not senses.has_enemy:
				_enter(State.FOLLOW)
				_tick_follow(senses)
			else:
				return _tick_engage(senses)
		State.WINDUP:
			_elapsed += delta
			if _elapsed + EPSILON >= _windup_time():
				_enter(State.RECOVER)
				return Event.STRIKE
		State.RECOVER:
			_elapsed += delta
			if _elapsed + EPSILON >= _data.attack_recovery:
				_enter(State.ENGAGE if senses.has_enemy else State.FOLLOW)
	return Event.NONE


## Dados do golpe deste companheiro, para conferir quem foi atingido.
func attack_hit(position: Vector2) -> HitInfo:
	var hit := HitInfo.new()
	hit.origin = position
	hit.direction = attack_direction
	hit.reach = _data.attack_reach
	hit.arc = deg_to_rad(_data.attack_arc_degrees)
	hit.damage = _data.attack_damage * damage_scale
	return hit


## Aplica um golpe recebido. Sem vida, ele não morre: cai e espera ser levantado (CB08).
func take_hit(hit: HitInfo) -> HitResult:
	if state == State.DOWNED or _grace_left > 0.0:
		return HitResult.IGNORED
	if health.damage(hit.damage) <= 0.0:
		return HitResult.IGNORED
	_grace_left = _data.hurt_grace_time
	if health.is_dead():
		_enter(State.DOWNED)
		return HitResult.DOWNED
	return HitResult.HURT


## Levanta o companheiro caído, com parte da vida. Devolve falso se ele não estava caído.
func revive() -> bool:
	if state != State.DOWNED:
		return false
	health.revive(_data.revive_health_ratio)
	_enter(State.FOLLOW)
	return true


# Fica perto do protagonista: anda até chegar a `follow_distance` e só volta a andar
# quando a distância passa da folga. A velocidade é a do modo do protagonista, um pouco
# maior para conseguir alcançá-lo; longe demais, ele corre, menos na furtividade (CP02).
func _tick_follow(senses: CompanionSenses) -> void:
	var to_leader := senses.leader_position - senses.position
	var distance := to_leader.length()
	if _walking:
		_walking = distance > _data.follow_distance
	else:
		_walking = distance > _data.follow_distance + _data.follow_slack
	if not _walking:
		wish_velocity = Vector2.ZERO
		return
	facing = to_leader / distance
	var speed := senses.leader_mode_speed * _data.catch_up_scale
	if distance > _data.sprint_distance and senses.leader_mode != MovementMode.Mode.CROUCH:
		speed = maxf(speed, _data.sprint_speed)
	wish_velocity = facing * speed * follow_speed_scale
	destination = senses.leader_position


func _tick_engage(senses: CompanionSenses) -> Event:
	var to_enemy := senses.enemy_position - senses.position
	var distance := to_enemy.length()
	if distance > EPSILON:
		facing = to_enemy / distance
	if distance <= _data.attack_range:
		attack_direction = facing
		_enter(State.WINDUP)
		return Event.WINDUP_STARTED
	wish_velocity = facing * _data.engage_speed
	destination = senses.enemy_position
	return Event.NONE


func _windup_time() -> float:
	return _data.attack_windup * maxf(windup_time_scale, 0.01)


func _enter(next: State) -> void:
	state = next
	_elapsed = 0.0
	_walking = false
	wish_velocity = Vector2.ZERO
