class_name ControlsReference
extends RefCounted
## A tabela do esquema de controles (UI09) como aparece em Opções > Controles: o nome de
## cada ação e o botão dela no teclado e no controle.
##
## Os botões vêm do `InputScheme`, pela `InputPrompts`; só os textos que o UI09 escreve de
## outro jeito (como "Inclinar pouco o analógico") ficam fixos aqui.

const MENU_CONFIRM: StringName = &"ui_accept"
const MENU_BACK: StringName = &"ui_cancel"


## Uma linha da tabela: o nome da ação e o texto de cada dispositivo.
class Row:
	extends RefCounted
	var name: String
	var keyboard: String
	var gamepad: String

	func _init(row_name: String, keyboard_text: String, gamepad_text: String) -> void:
		name = row_name
		keyboard = keyboard_text
		gamepad = gamepad_text


## As linhas da tabela, na ordem do UI09. O(a), com a o número de ações.
static func rows() -> Array[Row]:
	var move: Array[StringName] = [
		InputScheme.MOVE_UP, InputScheme.MOVE_LEFT, InputScheme.MOVE_DOWN, InputScheme.MOVE_RIGHT
	]
	var quick: Array[StringName] = [
		InputScheme.QUICK_1, InputScheme.QUICK_2, InputScheme.QUICK_3, InputScheme.QUICK_4
	]
	var tabs: Array[StringName] = [InputScheme.MENU_TAB_PREVIOUS, InputScheme.MENU_TAB_NEXT]
	var result: Array[Row] = [
		Row.new("Mover", _keys(move, " "), "Analógico esquerdo"),
		Row.new(
			"Andar devagar", "Segurar %s" % _key(InputScheme.WALK), "Inclinar pouco o analógico"
		),
		_row("Agachar (liga e desliga)", InputScheme.CROUCH),
		_row("Esquiva", InputScheme.DODGE),
		_row("Atacar (segurar: golpe carregado)", InputScheme.ATTACK),
		Row.new("Direção do ataque", "Cursor do mouse", "Analógico esquerdo"),
		_row("Interagir (segurar: levantar companheiro)", InputScheme.INTERACT),
		_row("Habilidade 1", InputScheme.ABILITY_1),
		_row("Habilidade 2", InputScheme.ABILITY_2),
		Row.new("Itens rápidos 1 a 4", _keys(quick, " "), "Direcional"),
		_row("Personagem (segurar: ver objetivo)", InputScheme.CHARACTER),
		Row.new("Mapa direto", _key(InputScheme.MAP), "Pelo menu Personagem"),
		_row("Pausa", InputScheme.PAUSE),
		Row.new("Confirmar, nos menus", "Enter ou clique", "A"),
		Row.new("Voltar, nos menus", "Esc", "B"),
		Row.new("Trocar de aba, nos menus", _keys(tabs, " e "), _buttons(tabs, " e ")),
	]
	return result


static func _row(name: String, action: StringName) -> Row:
	return Row.new(name, _key(action), InputPrompts.label(action, true))


static func _key(action: StringName) -> String:
	return InputPrompts.label(action, false)


static func _keys(actions: Array[StringName], separator: String) -> String:
	var labels := PackedStringArray()
	for action: StringName in actions:
		labels.append(InputPrompts.label(action, false))
	return separator.join(labels)


static func _buttons(actions: Array[StringName], separator: String) -> String:
	var labels := PackedStringArray()
	for action: StringName in actions:
		labels.append(InputPrompts.label(action, true))
	return separator.join(labels)
