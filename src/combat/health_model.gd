class_name HealthModel
extends RefCounted
## Vida de um personagem ou inimigo (SB04): não se recupera sozinha.
##
## A comida cura aos poucos (`heal_slowly` e `tick`), em `DIGEST_SECONDS`: ajuda depois de
## uma luta, mas não substitui o remédio no meio dela.
##
## Regra pura. A vida máxima pode ser reduzida por ferimentos (SB05), com
## `max_health_scale`, e aumentada pela evolução, com `bonus_max_health`.

## Segundos que a comida leva para devolver toda a vida que dá.
const DIGEST_SECONDS: float = 5.0

var base_max_health: float
var current: float
## Multiplica a vida máxima. O ferimento de arranhão usa 0.9 (SB05).
var max_health_scale: float = 1.0:
	set(value):
		max_health_scale = clampf(value, 0.01, 1.0)
		current = minf(current, max_health())
## Vida máxima a mais, antes da escala (o Vigor, RF12). Quando ela sobe, a vida atual
## sobe junto; quando desce, a vida só é cortada no novo máximo.
var bonus_max_health: float = 0.0:
	set(value):
		var wanted := maxf(value, 0.0)
		var gain := wanted - bonus_max_health
		bonus_max_health = wanted
		if gain > 0.0 and not is_dead():
			current += gain * max_health_scale
		current = minf(current, max_health())

## Vida que a comida ainda vai devolver, e quanto por segundo.
var _digesting: float = 0.0
var _digest_rate: float = 0.0


func _init(maximum: float) -> void:
	base_max_health = maxf(maximum, 1.0)
	current = base_max_health


func max_health() -> float:
	return (base_max_health + bonus_max_health) * max_health_scale


func is_dead() -> bool:
	return current <= 0.0


## Fração da vida que resta, de 0 a 1.
func ratio() -> float:
	return clampf(current / max_health(), 0.0, 1.0)


## Tira `amount` de vida e devolve quanto foi tirado de fato. Dano negativo não cura.
func damage(amount: float) -> float:
	if is_dead() or amount <= 0.0:
		return 0.0
	var applied := minf(amount, current)
	current -= applied
	return applied


## Devolve `amount` de vida, sem passar da máxima, e devolve quanto foi curado de fato.
## Só itens de cura e o descanso chamam isto.
func heal(amount: float) -> float:
	if is_dead() or amount <= 0.0:
		return 0.0
	var applied := minf(amount, max_health() - current)
	current += applied
	return applied


## Começa a devolver `amount` de vida aos poucos, ao longo de `DIGEST_SECONDS` (a comida).
## Doses seguidas se somam. Devolve quanto vai curar: nunca mais do que falta para a
## máxima, contando o que já está para entrar.
func heal_slowly(amount: float) -> float:
	if is_dead() or amount <= 0.0:
		return 0.0
	var queued := minf(amount, maxf(max_health() - current - _digesting, 0.0))
	_digesting += queued
	_digest_rate = _digesting / DIGEST_SECONDS
	return queued


## Vida que ainda vai entrar pela comida.
func digesting() -> float:
	return _digesting


## Faz a comida curar por `delta` segundos e devolve quanto curou. Quem morre perde o
## resto. O(1).
func tick(delta: float) -> float:
	if _digesting <= 0.0 or delta <= 0.0:
		return 0.0
	if is_dead():
		_digesting = 0.0
		return 0.0
	var step := minf(_digest_rate * delta, _digesting)
	_digesting -= step
	return heal(step)


## Traz de volta quem estava sem vida, com uma parte da vida máxima (`health_ratio`, de 0
## a 1). É assim que um companheiro caído é levantado (CB08). Devolve falso, sem mudar
## nada, se ainda havia vida.
func revive(health_ratio: float) -> bool:
	if not is_dead():
		return false
	current = max_health() * clampf(health_ratio, 0.01, 1.0)
	return true


## Volta à vida cheia, ao descansar ou ao recarregar o jogo.
func restore_full() -> void:
	current = max_health()
