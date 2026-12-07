class_name BossPattern
extends Node
## Os padrões de ataque de um chefe (RF07.4), por cima do cérebro comum dos infectados: a
## cada vez que o chefe volta a perseguir, este nó escolhe o próximo ataque e troca os
## números do golpe nos dados do próprio chefe (uma cópia, só dele).
##
## O Açougueiro do mercado tem três ataques:
## - Cutelada: de perto, um golpe largo, quase meia-volta.
## - Investida: de longe, prepara e atravessa 7 m em linha reta. Se bater numa parede no
##   meio do caminho, fica tonto por um tempo (a janela para bater nele).
## - Berro: para, berra e chama mais infectados (`roared`); o barulho atrai os de perto.
## Abaixo da metade da vida começa a fase 2: prepara mais rápido, descansa menos e o berro
## chama mais gente.

## Ele parou para berrar: o aviso antes de os outros chegarem.
signal roar_started
## O berro terminou: o lugar põe em jogo os chamados, em volta de `at_m`.
signal roared(at_m: Vector2, callers: int)
## A vida passou da metade: começou a fase 2.
signal enraged
## A investida bateu numa parede e ele ficou tonto.
signal crashed

enum Attack { SWIPE, CHARGE, ROAR }

## Distância a partir da qual ele prefere a investida.
const CHARGE_FROM_M: float = 4.0
const CHARGE_COOLDOWN: float = 6.0
const ROAR_COOLDOWN: float = 16.0
## A primeira investida e o primeiro berro esperam um pouco depois do início da luta.
const FIRST_CHARGE_WAIT: float = 2.5
const FIRST_ROAR_WAIT: float = 9.0
const ENRAGE_RATIO: float = 0.5
## Na fase 2, a preparação e o descanso encolhem para esta parte.
const ENRAGED_TIME_SCALE: float = 0.75
const ENRAGED_SPEED_SCALE: float = 1.25
const CALLERS: int = 2
const ENRAGED_CALLERS: int = 3
## Se a investida andou menos que esta parte do previsto, bateu em algo.
const CRASH_RATIO: float = 0.7
const CRASH_STUN: float = 1.6
## Raio do barulho do berro, em metros.
const ROAR_NOISE_M: float = 18.0

var _boss: Infected
var _noise: NoiseBus
var _attack: Attack = Attack.SWIPE
var _shapes: Dictionary = {}
var _base_chase_speed: float = 0.0
var _charge_wait: float = FIRST_CHARGE_WAIT
var _roar_wait: float = FIRST_ROAR_WAIT
var _enraged: bool = false
var _lunge_start: Vector2 = Vector2.INF


func _init() -> void:
	_shapes = {
		Attack.SWIPE: AttackShape.new(1.9, 0.55, 0.4, 0.12, 2.2, 170.0, 30.0, 0.8),
		Attack.CHARGE: AttackShape.new(7.5, 0.8, 7.0, 0.45, 1.4, 90.0, 35.0, 1.4),
		Attack.ROAR: AttackShape.new(30.0, 1.0, 0.0, 0.05, 0.05, 1.0, 0.1, 0.9),
	}


## Passa a comandar `boss`, que precisa ter dados só dele (uma cópia). `noise` recebe o
## barulho do berro; pode ser nulo.
func bind(boss: Infected, noise: NoiseBus) -> void:
	if boss == null or boss.data == null:
		GameLog.error("chefe", "BossPattern sem chefe: os ataques não mudam.")
		return
	# Dados lidos de arquivo são os mesmos para todo infectado do tipo: mudar o golpe aqui
	# mudaria o de todos. Só uma cópia (sem caminho) serve.
	if not boss.data.resource_path.is_empty():
		GameLog.error(
			"chefe", "BossPattern recusou dados compartilhados: %s." % boss.data.resource_path
		)
		return
	_boss = boss
	_noise = noise
	_base_chase_speed = boss.data.chase_speed
	boss.attack_telegraphed.connect(_on_telegraphed)
	boss.attack_struck.connect(_on_struck)
	_use(Attack.SWIPE)


func attack() -> Attack:
	return _attack


func is_enraged() -> bool:
	return _enraged


func boss() -> Infected:
	return _boss


func _physics_process(delta: float) -> void:
	if not _is_fighting():
		return
	_charge_wait -= delta
	_roar_wait -= delta
	if not _enraged and _boss.brain.health.ratio() <= ENRAGE_RATIO:
		_enrage()
	match _boss.brain.state:
		InfectedBrain.State.CHASE:
			_lunge_start = Vector2.INF
			_use(_next_attack())
		InfectedBrain.State.LUNGE:
			if _lunge_start == Vector2.INF:
				_lunge_start = _boss.position_m()


# Longe e com a investida pronta, investe; com o berro pronto, berra; senão, a cutelada.
func _next_attack() -> Attack:
	if _roar_wait <= 0.0:
		return Attack.ROAR
	var distance := _boss.position_m().distance_to(_boss.brain.destination)
	if distance >= CHARGE_FROM_M and _charge_wait <= 0.0:
		return Attack.CHARGE
	return Attack.SWIPE


func _use(attack_kind: Attack) -> void:
	_attack = attack_kind
	var time_scale := ENRAGED_TIME_SCALE if _enraged else 1.0
	(_shapes[attack_kind] as AttackShape).apply_to(_boss.data, time_scale)


func _enrage() -> void:
	_enraged = true
	_boss.data.chase_speed = _base_chase_speed * ENRAGED_SPEED_SCALE
	_roar_wait = minf(_roar_wait, 0.0)
	enraged.emit()


func _on_telegraphed() -> void:
	match _attack:
		Attack.ROAR:
			_roar_wait = ROAR_COOLDOWN
			roar_started.emit()
		Attack.CHARGE:
			_charge_wait = CHARGE_COOLDOWN


func _on_struck(_landed: bool) -> void:
	if not _is_fighting():
		return
	if _attack == Attack.ROAR:
		var at := _boss.position_m()
		if _noise != null:
			_noise.emit_noise(at, ROAR_NOISE_M)
		roared.emit(at, ENRAGED_CALLERS if _enraged else CALLERS)
	elif _attack == Attack.CHARGE and _lunge_start != Vector2.INF:
		var shape := _shapes[Attack.CHARGE] as AttackShape
		var moved := _boss.position_m().distance_to(_lunge_start)
		if moved < shape.lunge_distance * CRASH_RATIO:
			_boss.ailments.stun(CRASH_STUN)
			crashed.emit()
	_lunge_start = Vector2.INF


func _is_fighting() -> bool:
	return is_instance_valid(_boss) and _boss.active and not _boss.brain.is_dead()


## Os números de um ataque, aplicados aos dados do chefe antes da preparação.
class AttackShape:
	extends RefCounted

	var attack_range: float
	var windup: float
	var lunge_distance: float
	var lunge_time: float
	var reach: float
	var arc_degrees: float
	var damage: float
	var recovery: float

	func _init(
		range_m: float,
		windup_s: float,
		lunge_m: float,
		lunge_s: float,
		reach_m: float,
		arc: float,
		hit_damage: float,
		recovery_s: float
	) -> void:
		attack_range = range_m
		windup = windup_s
		lunge_distance = lunge_m
		lunge_time = lunge_s
		reach = reach_m
		arc_degrees = arc
		damage = hit_damage
		recovery = recovery_s

	## Troca os números do golpe em `data`; `time_scale` encolhe a preparação e o descanso.
	func apply_to(data: InfectedData, time_scale: float) -> void:
		data.attack_range = attack_range
		data.attack_windup = windup * time_scale
		data.lunge_distance = lunge_distance
		data.lunge_time = lunge_time
		data.attack_reach = reach
		data.attack_arc_degrees = arc_degrees
		data.attack_damage = damage
		data.attack_recovery = recovery * time_scale
