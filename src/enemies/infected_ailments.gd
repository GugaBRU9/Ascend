class_name InfectedAilments
extends RefCounted
## O que os fragmentos deixam num infectado (CR01): queimadura, lentidão, atordoamento e
## empurrão. Regra pura; o `Infected` pergunta a cada passo quanto dano a queimadura deu,
## quanto ele anda e se está atordoado.
##
## Efeitos iguais não somam: fica o mais forte, e o tempo é renovado.

## Tempo em que o empurrão acontece, em segundos.
const PUSH_TIME: float = 0.25
## A queimadura tira vida em pulsos, não a cada passo, para o golpe e o brilho de dano
## não se repetirem 60 vezes por segundo.
const BURN_TICK: float = 0.5

var burn_dps: float = 0.0
var burn_left: float = 0.0
var slow: float = 0.0
var slow_left: float = 0.0
var stun_left: float = 0.0

var _push: Vector2 = Vector2.ZERO
var _push_left: float = 0.0
var _burn_pending: float = 0.0
var _burn_clock: float = 0.0


func clear() -> void:
	burn_dps = 0.0
	burn_left = 0.0
	slow = 0.0
	slow_left = 0.0
	stun_left = 0.0
	_push = Vector2.ZERO
	_push_left = 0.0
	_burn_pending = 0.0
	_burn_clock = 0.0


func burn(dps: float, time: float) -> void:
	if dps <= 0.0 or time <= 0.0:
		return
	burn_dps = maxf(burn_dps, dps) if burn_left > 0.0 else dps
	burn_left = maxf(burn_left, time)


## Deixa o infectado mais lento: `fraction` de 0 a 1 da velocidade a menos.
func slow_down(fraction: float, time: float) -> void:
	if fraction <= 0.0 or time <= 0.0:
		return
	slow = clampf(maxf(slow, fraction) if slow_left > 0.0 else fraction, 0.0, 0.9)
	slow_left = maxf(slow_left, time)


func stun(time: float) -> void:
	stun_left = maxf(stun_left, time)


## Empurra `offset_m` metros, ao longo de `PUSH_TIME` segundos.
func push(offset_m: Vector2) -> void:
	if offset_m.is_zero_approx():
		return
	_push = offset_m / PUSH_TIME
	_push_left = PUSH_TIME


## Passa o tempo e devolve o dano da queimadura que cai neste passo: a cada `BURN_TICK`
## segundos e no fim dela. O(1).
func tick(delta: float) -> float:
	var damage := 0.0
	if burn_left > 0.0:
		_burn_pending += burn_dps * minf(delta, burn_left)
		_burn_clock += delta
		burn_left -= delta
		if _burn_clock >= BURN_TICK or burn_left <= 0.0:
			damage = _burn_pending
			_burn_pending = 0.0
			_burn_clock = 0.0
		if burn_left <= 0.0:
			burn_dps = 0.0
	if slow_left > 0.0:
		slow_left -= delta
		if slow_left <= 0.0:
			slow = 0.0
	stun_left = maxf(stun_left - delta, 0.0)
	_push_left = maxf(_push_left - delta, 0.0)
	return damage


func is_burning() -> bool:
	return burn_left > 0.0


func is_slowed() -> bool:
	return slow_left > 0.0


func is_stunned() -> bool:
	return stun_left > 0.0


func speed_scale() -> float:
	return 1.0 - slow if slow_left > 0.0 else 1.0


## Velocidade do empurrão agora, em m/s.
func push_velocity() -> Vector2:
	return _push if _push_left > 0.0 else Vector2.ZERO
