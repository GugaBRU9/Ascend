extends Node
## Dono único da pausa do jogo (UI06): menus e diálogos pedem a pausa e a devolvem aqui.
##
## Autoload `GamePause`. O jogo fica pausado enquanto pelo menos um dono segura a pausa.
## Assim, a caixa de diálogo e um menu abertos ao mesmo tempo não disputam o
## `SceneTree.paused`: fechar um não solta a pausa do outro.

signal changed(paused: bool)

# Identificadores de instância de quem segura a pausa. No máximo um punhado.
var _holders: PackedInt64Array = PackedInt64Array()


func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## Pede a pausa em nome de `holder`. Pedir duas vezes não empilha.
func hold(holder: Object) -> void:
	if holder == null:
		return
	var id := holder.get_instance_id()
	if not _holders.has(id):
		_holders.append(id)
	_apply()


## Devolve a pausa pedida por `holder`. O jogo só volta quando ninguém mais a segura.
func release(holder: Object) -> void:
	if holder == null:
		return
	var index := _holders.find(holder.get_instance_id())
	if index >= 0:
		_holders.remove_at(index)
	_apply()


func is_held_by(holder: Object) -> bool:
	return holder != null and _holders.has(holder.get_instance_id())


func is_paused() -> bool:
	return not _holders.is_empty()


## Solta a pausa de todos. Usado ao trocar de cena e entre testes.
func reset() -> void:
	_holders.clear()
	_apply()


# Quem foi liberado sem devolver a pausa não prende o jogo. O(n), com n donos.
func _apply() -> void:
	for index: int in range(_holders.size() - 1, -1, -1):
		if not is_instance_id_valid(_holders[index]):
			_holders.remove_at(index)
	var paused := not _holders.is_empty()
	if not is_inside_tree() or get_tree().paused == paused:
		return
	get_tree().paused = paused
	changed.emit(paused)
