class_name HealthModel
extends RefCounted
## Vida de um personagem ou inimigo (SB04): não se recupera sozinha.
##
## Regra pura. A vida máxima pode ser reduzida por ferimentos (SB05), com
## `max_health_scale`.

var base_max_health: float
var current: float
## Multiplica a vida máxima. O ferimento de arranhão usa 0.9 (SB05).
var max_health_scale: float = 1.0:
	set(value):
		max_health_scale = clampf(value, 0.01, 1.0)
		current = minf(current, max_health())


func _init(maximum: float) -> void:
	base_max_health = maxf(maximum, 1.0)
	current = base_max_health


func max_health() -> float:
	return base_max_health * max_health_scale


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
