extends FlowCase
## Apagar save com entrada simulada, como no Hollow Knight: cada espaço com save tem uma
## lixeira à frente, em Novo jogo e em Carregar. A seta para a esquerda chega nela, o clique
## também, e a pergunta tem todas as letras ("Apagar para sempre" ou "Cancelar"). O Apagar
## das ações do espaço fica no teste do menu principal (test_flow_menus).


func test_each_saved_slot_has_a_trash_in_front() -> void:
	Session.store.write(1, _saved_game(100))
	var menu := _main_menu()
	await frames(3)
	assert_false(menu.enabled_labels().has("Apagar save"), "apagar fica na lixeira, não no menu")
	await _open_from_root(menu, MainMenu.LOAD)
	var slots := menu.slots()
	assert_eq(_side_icon(slots.list(), &"espaco_1"), MenuIcons.ERASE, "o save tem lixeira")
	assert_eq(_side_icon(slots.list(), &"espaco_0"), &"", "o espaço vazio não tem")
	assert_true(menu.hint_text().contains("apagar"), "o rodapé diz como chegar nela")
	await _tap_ui(InputScheme.MOVE_LEFT)
	assert_true(slots.list().on_side, "a seta para a esquerda marca a lixeira")
	await _tap_ui(InputScheme.MOVE_RIGHT)
	assert_false(slots.list().on_side, "e a da direita volta para o espaço")
	await _tap_ui(InputScheme.MOVE_LEFT)
	await _tap_ui(MenuInput.ACCEPT)
	assert_true(slots.detail_text().begins_with("Apagar o espaço 2"), "a pergunta vem direto")
	assert_eq(slots.action_list().selected_id(), SaveSlotsScreen.ERASE_NO, "Cancelar marcado")
	await _tap_ui(MenuInput.ACCEPT)
	assert_true(Session.store.has(1), "cancelar não apaga")
	assert_eq(slots.level(), 0, "volta para a lista")
	assert_true(slots.list().on_side, "com a lixeira marcada")
	await _tap_ui(MenuInput.ACCEPT)
	slots.action_list().select_id(SaveSlotsScreen.ERASE_YES)
	await _tap_ui(MenuInput.ACCEPT)
	assert_false(Session.store.has(1), "Apagar para sempre apaga")
	assert_eq(slots.feedback_text(), "Espaço 2 apagado.", "com retorno")
	assert_eq(slots.level(), 0, "e volta para a lista")
	await _tap_ui(MenuInput.BACK)
	assert_false(menu.enabled_labels().has("Carregar"), "sem save, Carregar apaga")


func test_new_game_trash_answers_the_mouse() -> void:
	Session.store.write(0, _saved_game(100))
	var menu := _main_menu()
	await frames(3)
	await _open_from_root(menu, MainMenu.NEW_GAME)
	var slots := menu.slots()
	var view := slots.list_view()
	assert_eq(_side_icon(slots.list(), &"espaco_0"), MenuIcons.ERASE, "Novo jogo também tem")
	assert_eq(_side_icon(slots.list(), &"espaco_1"), &"", "só nos espaços com save")
	var empty_row := view.row_at(1)
	assert_eq(empty_row.side_width(), view.row_at(0).side_width(), "os nomes ficam alinhados")
	await frames(2)
	view.row_at(0).clicked.emit(true)
	await frames(1)
	assert_eq(slots.level(), 1, "o clique na lixeira abre a pergunta")
	assert_true(slots.detail_text().begins_with("Apagar o espaço 1"), "do espaço clicado")
	await _tap_ui(MenuInput.BACK)
	assert_true(slots.list().on_side, "Voltar também devolve à lixeira")
	await _tap_ui(MenuInput.ACCEPT)
	slots.action_list().select_id(SaveSlotsScreen.ERASE_YES)
	await _tap_ui(MenuInput.ACCEPT)
	assert_false(Session.store.has(0), "apagado pelo Novo jogo")
	assert_eq(_side_icon(slots.list(), &"espaco_0"), &"", "e a lixeira some")
	assert_false(slots.list().on_side, "com a marca de volta no espaço")
	await _tap_ui(MenuInput.ACCEPT)
	assert_false(_is_enabled(slots.action_list(), SaveSlotsScreen.ERASE), "vazio não tem Apagar")


func _tap_ui(action: StringName) -> void:
	await tap(action)
	await frames(1)


func _main_menu() -> MainMenu:
	var menu := (load(ScenePaths.MAIN_MENU) as PackedScene).instantiate() as MainMenu
	menu.acts_on_requests = false
	world.add_child(menu)
	return menu


func _open_from_root(menu: MainMenu, id: StringName) -> void:
	while menu.level() > 0:
		await _tap_ui(MenuInput.BACK)
	for _step: int in 8:
		if menu.selected_id() == id:
			break
		await _tap_ui(InputScheme.MOVE_DOWN)
	await _tap_ui(MenuInput.ACCEPT)


func _saved_game(saved_at: int) -> SaveGame:
	var game := SaveGame.new()
	game.saved_at = saved_at
	game.evolution = EvolutionState.new().to_dict()
	return game


func _is_enabled(list: MenuList, id: StringName) -> bool:
	for index: int in list.size():
		if list.item_at(index).id == id:
			return list.item_at(index).enabled
	return false


func _side_icon(list: MenuList, id: StringName) -> StringName:
	for index: int in list.size():
		if list.item_at(index).id == id:
			return list.item_at(index).side_icon
	return &"__sem_linha__"
