class_name Surge
extends Node
## O surto da cena 10 (um evento do roteiro, não uma habilidade): a tela entra em câmera
## lenta e o protagonista se move mais rápido do que nunca. Dura até `stop` ou até o nó sair
## da árvore (o lugar fechar), o que sempre devolve o tempo do jogo ao normal.

## O tempo do mundo durante o surto e o quanto o protagonista fica mais rápido do que o
## normal, já descontada a câmera lenta.
const WORLD_SCALE: float = 0.45
const PLAYER_BOOST: float = 1.3

var _player: Player
var _active: bool = false


## Liga o surto no protagonista. Ligar de novo não muda nada.
func start(player: Player) -> void:
	if _active or player == null:
		return
	_active = true
	_player = player
	Engine.time_scale = WORLD_SCALE
	player.surge_scale = PLAYER_BOOST / WORLD_SCALE


func stop() -> void:
	if not _active:
		return
	_active = false
	Engine.time_scale = 1.0
	if is_instance_valid(_player):
		_player.surge_scale = 1.0
	_player = null


func is_active() -> bool:
	return _active


func _exit_tree() -> void:
	stop()
