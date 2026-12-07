class_name GuideCall
extends Node
## Quando o companheiro guia (o Caio, a partir da cena 3) e o protagonista se afasta do
## caminho, o guia chama: "A sala é pro outro lado, cara."
##
## Confere duas vezes por segundo. O guia chama se o protagonista está longe dele e mais
## longe do destino do que ele; depois espera `cooldown` segundos para chamar de novo.

const CHECK_INTERVAL: float = 0.5

var guide: Companion
var player: Player
## O que o guia diz.
var line: String = ""
## A partir de quantos metros do guia o protagonista conta como afastado.
var max_distance_m: float = 8.0
var cooldown: float = 8.0

var _check_left: float = 0.0
var _quiet_left: float = 0.0
var _calls: int = 0


func _init(guide_companion: Companion, leader: Player, call_line: String) -> void:
	guide = guide_companion
	player = leader
	line = call_line


## Quantas vezes o guia já chamou.
func calls() -> int:
	return _calls


## O(1) a cada meio segundo.
func _process(delta: float) -> void:
	_quiet_left = maxf(_quiet_left - delta, 0.0)
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_INTERVAL
	if should_call():
		_quiet_left = cooldown
		_calls += 1
		SpeechBubble.say_on(guide, line)


## Diz se o protagonista se afastou do caminho e o guia pode chamar agora.
func should_call() -> bool:
	if not is_instance_valid(guide) or not is_instance_valid(player) or _quiet_left > 0.0:
		return false
	if not guide.is_guiding() or not player.controls_enabled:
		return false
	var from_guide := player.position_m().distance_to(guide.position_m())
	if from_guide <= max_distance_m:
		return false
	var goal := guide.guide_point()
	return player.position_m().distance_to(goal) > guide.position_m().distance_to(goal)
