class_name LayoutGate
extends Node
## Diz quando um contêiner recém-montado já foi arranjado e pode aceitar o mouse.
##
## Antes do arranjo, os filhos de um contêiner ficam empilhados num canto, e um movimento
## ou clique ali cairia no último. O arranjo acontece entre o quadro em que o contêiner
## muda e o próximo `_process`; este nó, filho do contêiner, abre a passagem nesse
## `_process`. Quem o usa chama `close` ao mudar os filhos ou ao reaparecer.

var _open: bool = false


func is_open() -> bool:
	return _open


## Fecha a passagem até o próximo quadro.
func close() -> void:
	_open = false
	set_process(true)


func _process(_delta: float) -> void:
	_open = true
	set_process(false)
