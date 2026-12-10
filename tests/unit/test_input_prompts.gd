extends TestCase
## UI08: os avisos mostram o botão do dispositivo em uso.


func test_keyboard_and_mouse_names() -> void:
	assert_eq(InputPrompts.label(InputScheme.INTERACT, false), "E", "Interagir no teclado")
	assert_eq(InputPrompts.label(InputScheme.DODGE, false), "Espaço", "teclas com nome próprio")
	assert_eq(InputPrompts.label(InputScheme.ATTACK, false), "Mouse esq.", "botão do mouse")
	assert_eq(InputPrompts.label(InputScheme.MOVE_UP, false), "W", "tecla de movimento")


func test_gamepad_names() -> void:
	assert_eq(InputPrompts.label(InputScheme.INTERACT, true), "Y", "Interagir no controle")
	assert_eq(InputPrompts.label(InputScheme.DODGE, true), "A", "esquiva no controle")
	assert_eq(InputPrompts.label(InputScheme.MOVE_UP, true), "Analógico", "movimento no analógico")
	assert_eq(InputPrompts.label(InputScheme.QUICK_1, true), "Direcional cima", "direcional")


func test_actions_missing_on_a_device_have_no_name() -> void:
	assert_eq(
		InputPrompts.label(InputScheme.WALK, true), "", "andar devagar não tem botão no controle"
	)
	assert_eq(InputPrompts.label(&"acao_que_nao_existe", false), "", "ação desconhecida")


func test_hint_puts_the_button_before_the_text() -> void:
	assert_eq(InputPrompts.hint(InputScheme.INTERACT, "Falar", false), "[E] Falar", "no teclado")
	assert_eq(InputPrompts.hint(InputScheme.INTERACT, "Falar", true), "[Y] Falar", "no controle")
	assert_eq(InputPrompts.hint(InputScheme.WALK, "Andar", true), "Andar", "sem botão, só o texto")


func test_the_map_hint_names_the_way_on_each_device() -> void:
	assert_eq(
		InputPrompts.map_hint("a casa", false), "[M] mapa: a casa", "no teclado, a tecla do mapa"
	)
	var pad := InputPrompts.map_hint("a casa", true)
	assert_true(pad.begins_with("["), "no controle, o botão de Personagem")
	assert_true(pad.contains("Personagem > Mapa: a casa"), "e o caminho até a aba Mapa")
