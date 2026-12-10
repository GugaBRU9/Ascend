class_name DeathScreen
extends MenuLayer
## A tela de quando o protagonista morre (CB09 e RF10). Diz o que acontece agora: voltar
## ao último salvamento ou, no permadeath (RF10.1), o fim da partida. Pausa o jogo e espera
## Confirmar; não tem opções, então não conta como um dos 5 menus.

signal confirmed

const TITLE: String = "Você morreu."
const BACK_TO_SAVE: String = "O que não foi salvo se perdeu. Voltando ao último salvamento."
const NO_SAVE: String = "Sem jogo salvo: a sala recomeça do início."
const PERMADEATH: String = "Modo permadeath: este save foi apagado."
const TEXT_WIDTH: float = 460.0

var _message: Label
var _hint: Label


func _init() -> void:
	super()
	layer = 98
	add_child(MenuStyle.backdrop())
	var column := MenuStyle.centered_panel(self)
	column.add_child(MenuStyle.title(TITLE))
	_message = MenuStyle.label("")
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.custom_minimum_size.x = TEXT_WIDTH
	column.add_child(_message)
	_hint = MenuStyle.hint()
	column.add_child(_hint)


## Mostra a tela com o texto do caso: `outcome` é BACK_TO_SAVE, NO_SAVE ou PERMADEATH.
func show_outcome(outcome: String) -> bool:
	_message.text = outcome
	return open_menu()


func message() -> String:
	return _message.text


func _read_input() -> void:
	if MenuInput.accept():
		close_menu()
		confirmed.emit()


func _refresh_hint() -> void:
	_hint.text = "[%s] continuar" % ("A" if InputDevice.is_gamepad() else "Enter")
