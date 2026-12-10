extends Node
## Por onde passam os avisos curtos do canto da tela (UI01): item pego, descoberta, nível
## novo.
##
## Autoload `Notices`. Quem tem algo a avisar chama `post`; o HUD escuta e mostra. Sem HUD
## na cena, o aviso só se perde.

signal posted(text: String)


func post(text: String) -> void:
	if text.strip_edges().is_empty():
		return
	posted.emit(text)
