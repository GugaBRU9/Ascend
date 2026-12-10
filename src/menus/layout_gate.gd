class_name LayoutGate
extends RefCounted
## Diz quando um contêiner recém-montado já foi arranjado e pode aceitar o mouse.
##
## Antes do arranjo, os filhos de um contêiner ficam empilhados num canto, e um movimento
## ou clique ali cairia num filho qualquer. O arranjo acontece no fim do quadro em que o
## contêiner muda; a passagem abre dois quadros depois de `close`, que quem usa chama ao
## mudar os filhos, ao entrar em cena e ao reaparecer.

## Quadros de espera depois de `close`.
const WAIT_FRAMES: int = 2

var _closed_frame: int = Engine.get_process_frames()


func is_open() -> bool:
	return Engine.get_process_frames() >= _closed_frame + WAIT_FRAMES


## Fecha a passagem até o arranjo acontecer.
func close() -> void:
	_closed_frame = Engine.get_process_frames()
