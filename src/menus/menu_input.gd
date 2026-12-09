class_name MenuInput
extends RefCounted
## Leitura dos botões dentro dos menus (UI09): andar pelas opções, confirmar, voltar e
## trocar de aba.
##
## Os menus leem os botões a cada quadro, mesmo com o jogo pausado. Confirmar e Voltar
## usam as ações padrão da engine (`ui_accept` e `ui_cancel`).

const ACCEPT: StringName = &"ui_accept"
const BACK: StringName = &"ui_cancel"
const UP: Array[StringName] = [InputScheme.MOVE_UP, &"ui_up"]
const DOWN: Array[StringName] = [InputScheme.MOVE_DOWN, &"ui_down"]
const LEFT: Array[StringName] = [InputScheme.MOVE_LEFT, &"ui_left"]
const RIGHT: Array[StringName] = [InputScheme.MOVE_RIGHT, &"ui_right"]
## Botões que precisam estar soltos para um menu recém-aberto começar a ler: o aperto
## que abriu o menu não vale dentro dele.
const ARM_ACTIONS: Array[StringName] = [
	ACCEPT, BACK, InputScheme.PAUSE, InputScheme.CHARACTER, InputScheme.MAP
]
## Botões que precisam estar soltos para o jogo voltar: o aperto que fechou o menu não
## vira uma ação do personagem.
const RESUME_ACTIONS: Array[StringName] = [
	ACCEPT,
	BACK,
	InputScheme.PAUSE,
	InputScheme.CHARACTER,
	InputScheme.MAP,
	InputScheme.ATTACK,
	InputScheme.INTERACT,
	InputScheme.DODGE,
	InputScheme.CROUCH,
	InputScheme.ABILITY_1,
	InputScheme.ABILITY_2,
]
## Ações de menu que os testes apertam e soltam.
const ENGINE_ACTIONS: Array[StringName] = [
	ACCEPT, BACK, &"ui_up", &"ui_down", &"ui_left", &"ui_right"
]


static func accept() -> bool:
	return Input.is_action_just_pressed(ACCEPT)


static func back() -> bool:
	return Input.is_action_just_pressed(BACK)


static func up() -> bool:
	return any_just_pressed(UP)


static func down() -> bool:
	return any_just_pressed(DOWN)


static func left() -> bool:
	return any_just_pressed(LEFT)


static func right() -> bool:
	return any_just_pressed(RIGHT)


static func tab_previous() -> bool:
	return Input.is_action_just_pressed(InputScheme.MENU_TAB_PREVIOUS)


static func tab_next() -> bool:
	return Input.is_action_just_pressed(InputScheme.MENU_TAB_NEXT)


## Diz se um menu recém-aberto já pode ler os botões.
static func can_arm() -> bool:
	return not any_pressed(ARM_ACTIONS)


## Diz se o jogo já pode voltar depois de um menu fechar.
static func can_resume() -> bool:
	return not any_pressed(RESUME_ACTIONS)


static func any_pressed(actions: Array[StringName]) -> bool:
	for action: StringName in actions:
		if Input.is_action_pressed(action):
			return true
	return false


static func any_just_pressed(actions: Array[StringName]) -> bool:
	for action: StringName in actions:
		if Input.is_action_just_pressed(action):
			return true
	return false


## `template` com dois `%s`: o botão de escolher (cima e baixo) e o de confirmar, no
## dispositivo em uso. As dicas da primeira vez nas telas usam isto.
static func first_time_tip(template: String, gamepad: bool) -> String:
	return template % [_move_label(gamepad), "A" if gamepad else "Enter"]


## Rodapé com os botões do menu, no dispositivo em uso (UI08). `extra` entra no meio, para
## os botões que só valem numa tela.
static func hint(gamepad: bool, extra: String = "") -> String:
	var parts := PackedStringArray(["[%s] escolher" % _move_label(gamepad)])
	if not extra.is_empty():
		parts.append(extra)
	parts.append("[%s] confirmar" % ("A" if gamepad else "Enter"))
	parts.append("[%s] voltar" % ("B" if gamepad else "Esc"))
	return "   ".join(parts)


static func _move_label(gamepad: bool) -> String:
	var up_label := InputPrompts.label(InputScheme.MOVE_UP, gamepad)
	var down_label := InputPrompts.label(InputScheme.MOVE_DOWN, gamepad)
	return up_label if up_label == down_label else "%s / %s" % [up_label, down_label]
