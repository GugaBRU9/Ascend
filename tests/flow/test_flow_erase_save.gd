extends FlowCase
## Apagar save pelo menu principal, com entrada simulada: a entrada própria "Apagar save",
## o Apagar no Novo jogo e a pergunta com todas as letras ("Apagar para sempre" ou
## "Cancelar"). O Apagar do Carregar fica no teste do menu principal (test_flow_menus).


func test_the_main_menu_has_its_own_erase_save() -> void:
	Session.store.write(1, _saved_game(100))
	var menu := _main_menu()
	await frames(3)
	assert_true(menu.enabled_labels().has("Apagar save"), "Apagar save fica no menu principal")
	await _open_from_root(menu, MainMenu.ERASE)
	var slots := menu.slots()
	assert_eq(slots.detail_text(), "Escolha o espaço que vai ser apagado.", "diz o que faz")
	assert_false(_is_enabled(slots.list(), &"espaco_0"), "espaço vazio não se apaga")
	assert_eq(slots.list().selected_id(), &"espaco_1", "o espaço com save vem marcado")
	await _tap_ui(MenuInput.ACCEPT)
	assert_true(slots.detail_text().begins_with("Apagar o espaço 2"), "a pergunta vem direto")
	slots.action_list().select_id(SaveSlotsScreen.ERASE_YES)
	await _tap_ui(MenuInput.ACCEPT)
	assert_false(Session.store.has(1), "apaga")
	assert_eq(slots.level(), 0, "e volta para a lista")
	await _tap_ui(MenuInput.BACK)
	assert_false(menu.enabled_labels().has("Apagar save"), "sem save, Apagar save apaga")
	assert_false(menu.enabled_labels().has("Carregar"), "e Carregar também")


func test_new_game_can_erase_an_occupied_slot() -> void:
	Session.store.write(0, _saved_game(100))
	var menu := _main_menu()
	await frames(3)
	await _open_from_root(menu, MainMenu.NEW_GAME)
	var slots := menu.slots()
	await _tap_ui(MenuInput.ACCEPT)
	assert_true(_is_enabled(slots.action_list(), SaveSlotsScreen.ERASE), "espaço ocupado apaga")
	slots.action_list().select_id(SaveSlotsScreen.ERASE)
	await _tap_ui(MenuInput.ACCEPT)
	slots.action_list().select_id(SaveSlotsScreen.ERASE_YES)
	await _tap_ui(MenuInput.ACCEPT)
	assert_false(Session.store.has(0), "apagado pelo Novo jogo")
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
