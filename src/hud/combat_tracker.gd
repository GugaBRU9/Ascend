class_name CombatTracker
extends RefCounted
## Diz se o protagonista está em combate, para o HUD saber o que mostrar (UI01).
##
## O documento não define "em combate". Aqui vale: algum infectado persegue o grupo, ou um
## golpe foi dado ou levado nos últimos segundos.

## Tempo, em segundos, que um golpe mantém o combate valendo.
const HIT_MEMORY: float = 4.0

var _hunters: int = 0
var _since_hit: float = HIT_MEMORY


## Registra um golpe dado ou levado agora.
func note_hit() -> void:
	_since_hit = 0.0


## Informa quantos infectados perseguem o grupo agora.
func set_hunters(count: int) -> void:
	_hunters = maxi(count, 0)


## Avança `delta` segundos. Devolve se o combate vale. O(1).
func tick(delta: float) -> bool:
	_since_hit = minf(_since_hit + delta, HIT_MEMORY)
	return in_combat()


func in_combat() -> bool:
	return _hunters > 0 or _since_hit < HIT_MEMORY
