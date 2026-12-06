extends FlowCase
## Fluxo da etapa 5, menus: Pausa, Opções, Personagem e Menu principal (UI03 a UI07), com
## entrada simulada. Todo menu pausa o jogo, abre e fecha com um botão e não passa de dois
## níveis.

const START := Vector2(10.0, 10.0)
const SETTINGS_PATH: String = "user://opcoes_de_teste.json"

var _player: Player
var _party: Party
var _menus: GameMenus
var _events: PackedStringArray


func before_each() -> void:
	_player = spawn_player(START)
	_party = spawn_party(_player)
	_party.add_companion(companion_data(CAIO_PATH), START + Vector2(1.5, 0.0))
	_menus = GameMenus.new()
	_menus.player = _player
	_menus.party = _party
	world.add_child(_menus)
	_events = PackedStringArray()
	_menus.pause.opened.connect(func() -> void: _events.append("pausa abriu"))
	_menus.pause.closed.connect(func() -> void: _events.append("pausa fechou"))
	_menus.main_menu_requested.connect(func() -> void: _events.append("menu principal"))
	CharacterMenu.last_tab = CharacterMenu.Tab.BACKPACK
	Settings.path = SETTINGS_PATH


func test_escape_opens_and_closes_the_pause_menu() -> void:
	await frames(5)
	await _tap_escape()
	assert_true(_menus.pause.is_open(), "Esc abre a Pausa (UI04)")
	assert_true(tree.paused, "e o jogo pausa (UI06)")
	assert_eq(_menus.pause.selected_id(), PauseMenu.CONTINUE, "a marca começa em Continuar")
	var before := position_m(_player)
	press(InputScheme.MOVE_RIGHT)
	await frames(30)
	release(InputScheme.MOVE_RIGHT)
	assert_vector_almost(position_m(_player), before, "pausado, o protagonista não anda")
	await _tap_escape()
	await frames(3)
	assert_false(_menus.pause.is_open(), "o mesmo botão fecha")
	assert_false(tree.paused, "e o jogo volta")
	assert_eq(_events, PackedStringArray(["pausa abriu", "pausa fechou"]), "com os dois avisos")


func test_the_press_that_closes_the_menu_is_not_a_dodge() -> void:
	await _open_pause()
	# Espaço é Confirmar nos menus e Esquiva no jogo.
	press(MenuInput.ACCEPT)
	press(InputScheme.DODGE)
	await frames(20)
	assert_false(_menus.pause.is_open(), "Continuar fecha o menu")
	assert_true(tree.paused, "mas o jogo espera o botão ser solto")
	release(MenuInput.ACCEPT)
	release(InputScheme.DODGE)
	await frames(5)
	assert_false(tree.paused, "solto o botão, o jogo volta")
	assert_eq(_player.state, Player.State.NORMAL, "e o aperto não virou uma esquiva")
	assert_eq(_player.dodge_charges(), _player.tuning.dodge_charges, "nenhuma carga foi gasta")


func test_options_change_video_and_save() -> void:
	await _open_pause()
	await _tap_ui(InputScheme.MOVE_DOWN)
	assert_eq(_menus.pause.selected_id(), PauseMenu.OPTIONS, "descer marca Opções")
	await _tap_ui(MenuInput.ACCEPT)
	assert_eq(_menus.pause.level(), 1, "Confirmar abre as Opções: primeiro nível")
	assert_eq(_menus.pause.selected_id(), OptionsScreen.VIDEO, "com Vídeo marcado")
	await _tap_ui(MenuInput.ACCEPT)
	assert_eq(_menus.pause.level(), 2, "o detalhe só aparece depois de escolhido (UX05, UI05)")
	var options := _menus.pause.options()
	assert_eq(options.video_value(OptionsScreen.RESOLUTION), "1280 x 720", "a resolução atual")
	await _tap_ui(&"ui_right")
	assert_eq(options.video_value(OptionsScreen.RESOLUTION), "1600 x 900", "direita muda")
	assert_eq(Settings.current.resolution, Vector2i(1600, 900), "e vale na hora")
	await _tap_ui(InputScheme.MOVE_DOWN)
	await _tap_ui(MenuInput.ACCEPT)
	assert_eq(
		options.video_value(OptionsScreen.FULLSCREEN), "Ligada", "Confirmar liga a tela cheia"
	)
	await _tap_ui(InputScheme.MOVE_DOWN)
	await _tap_ui(&"ui_left")
	assert_eq(options.video_value(OptionsScreen.FPS_LIMIT), "30", "esquerda volta um valor")
	assert_true(FileAccess.file_exists(SETTINGS_PATH), "as opções são gravadas a cada mudança")
	Settings.current = GameSettings.new()
	Settings.load_from_disk()
	assert_eq(Settings.current.resolution, Vector2i(1600, 900), "e lidas de volta do disco")
	assert_true(Settings.current.fullscreen, "com a tela cheia")
	assert_eq(Settings.current.fps_limit, 30, "e o limite de FPS")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_PATH))
	await _tap_ui(MenuInput.BACK)
	assert_eq(_menus.pause.level(), 1, "Voltar sobe um nível (UX06)")
	await _tap_ui(MenuInput.BACK)
	assert_eq(_menus.pause.level(), 0, "e mais um")
	assert_true(_menus.pause.is_open(), "ainda dentro da Pausa")
	await _tap_ui(MenuInput.BACK)
	await frames(3)
	assert_false(_menus.pause.is_open(), "Voltar na lista da Pausa fecha o menu")


func test_a_damaged_settings_file_falls_back_to_defaults() -> void:
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	file.store_string('{"resolution": [1, 1], "fullscreen": true, "fps_limit": 30, "locale": 3}')
	file.close()
	Settings.load_from_disk()
	assert_eq(Settings.current.resolution, Vector2i(1280, 720), "um valor fora da lista não entra")
	assert_true(Settings.current.fullscreen, "o que está certo no arquivo vale")
	assert_eq(Settings.current.fps_limit, 30, "campo a campo")
	assert_eq(Settings.current.locale, "pt_BR", "e o idioma inválido volta ao padrão")
	file = FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	file.store_string("isto não é JSON {")
	file.close()
	Settings.load_from_disk()
	assert_false(Settings.current.fullscreen, "um arquivo ilegível não muda nada: valem os padrões")
	file = FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	file.store_string('{"fullscreen": true, "lixo": "%s"}' % "x".repeat(8000))
	file.close()
	Settings.load_from_disk()
	assert_false(Settings.current.fullscreen, "nem um arquivo grande demais")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_PATH))
	Settings.load_from_disk()
	assert_eq(Settings.current.fps_limit, 60, "sem arquivo, valem os padrões")


func test_controls_screen_shows_the_scheme() -> void:
	await _open_pause()
	await _tap_ui(InputScheme.MOVE_DOWN)
	await _tap_ui(MenuInput.ACCEPT)
	await _tap_ui(InputScheme.MOVE_DOWN)
	assert_eq(_menus.pause.selected_id(), OptionsScreen.CONTROLS, "o segundo item é Controles")
	await _tap_ui(MenuInput.ACCEPT)
	assert_eq(_menus.pause.level(), 2, "que abre a tabela do esquema")
	assert_eq(_menus.pause.options().controls_row_count(), 16, "com as 16 linhas do UI09")
	# No controle, Start fecha o menu de qualquer nível.
	await tap(InputScheme.PAUSE)
	await frames(3)
	assert_false(_menus.pause.is_open(), "Start fecha a Pausa mesmo de dentro das Opções")
	assert_false(tree.paused, "e o jogo volta")


func test_back_to_main_menu_is_requested_not_done_here() -> void:
	await _open_pause()
	await _tap_ui(InputScheme.MOVE_UP)
	assert_eq(_menus.pause.selected_id(), PauseMenu.MAIN_MENU, "subir da primeira dá a volta")
	await _tap_ui(MenuInput.ACCEPT)
	assert_eq(
		_events[_events.size() - 1],
		"menu principal",
		"o menu pede a troca de cena a quem cuida dela"
	)


func test_character_menu_tabs() -> void:
	await frames(5)
	await _tap_character()
	var character := _menus.character
	assert_true(character.is_open(), "um toque em Tab abre o Personagem (UI04)")
	assert_true(tree.paused, "e o jogo pausa (UI06)")
	assert_eq(character.current_tab(), CharacterMenu.Tab.BACKPACK, "na primeira aba")
	assert_true(character.tab_lines().has("Arma: Pé de cabra"), "a Mochila mostra a arma")
	assert_true(character.tab_lines().has("Caio: 90 de 90 de vida"), "e o grupo")
	await _tap_ui(InputScheme.MENU_TAB_NEXT)
	assert_eq(character.current_tab(), CharacterMenu.Tab.EVOLUTION, "E passa para a aba seguinte")
	await _tap_ui(InputScheme.MENU_TAB_PREVIOUS)
	await _tap_ui(InputScheme.MENU_TAB_PREVIOUS)
	assert_eq(character.current_tab(), CharacterMenu.Tab.JOURNAL, "Q volta, dando a volta")
	assert_true(character.tab_lines().has("Pessoas: Caio"), "o Diário lista quem ele conheceu")
	assert_true(character.tab_lines().has("Sem objetivo no momento."), "e o objetivo")
	await tap(InputScheme.CHARACTER)
	await frames(5)
	assert_false(character.is_open(), "o mesmo botão fecha")
	assert_false(tree.paused, "o jogo volta")
	await frames(10)
	assert_false(character.is_open(), "e soltar o botão que fechou não abre de novo")
	Story.set_objective(Objective.new(&"teste", "Ligue o alarme do carro."))
	await _tap_character()
	assert_eq(character.current_tab(), CharacterMenu.Tab.JOURNAL, "abre na última aba usada (UI07)")
	assert_true(character.tab_lines().has("Objetivo: Ligue o alarme do carro."), "já atualizada")
	await _tap_ui(MenuInput.BACK)
	await frames(3)
	assert_false(character.is_open(), "Voltar também fecha (UX06)")


func test_map_button_opens_the_map_tab() -> void:
	await frames(5)
	await tap(InputScheme.MAP)
	await frames(2)
	assert_true(_menus.character.is_open(), "M abre o Personagem")
	assert_eq(_menus.character.current_tab(), CharacterMenu.Tab.MAP, "direto no Mapa (UI09)")
	await tap(InputScheme.MAP)
	await frames(3)
	assert_false(_menus.character.is_open(), "e M fecha")
	await _tap_character()
	assert_eq(_menus.character.current_tab(), CharacterMenu.Tab.MAP, "o Mapa vira a última aba")
	await _tap_escape()
	await frames(3)
	assert_false(_menus.is_any_open(), "Esc fecha o Personagem sem abrir a Pausa")


func test_menus_do_not_open_over_each_other_or_over_a_dialogue() -> void:
	await _open_pause()
	await tap(InputScheme.CHARACTER)
	await frames(3)
	assert_false(_menus.character.is_open(), "com a Pausa aberta, o Personagem não abre")
	assert_true(_menus.pause.is_open(), "e a Pausa continua")
	await _tap_ui(MenuInput.BACK)
	await frames(3)
	var box := DialogueBox.new()
	world.add_child(box)
	assert_true(
		box.open(DialogueLoader.load_named("sala_lia"), StoryState.new()), "um diálogo abre"
	)
	await frames(2)
	await _tap_escape()
	await _tap_character()
	assert_false(_menus.is_any_open(), "com um diálogo aberto, nenhum menu abre")
	assert_true(box.is_open(), "e o diálogo continua")


func test_pause_has_one_owner_at_a_time() -> void:
	var box := DialogueBox.new()
	world.add_child(box)
	box.open(DialogueLoader.load_named("sala_lia"), StoryState.new())
	assert_true(GamePause.is_held_by(box), "o diálogo pede a pausa")
	GamePause.hold(self)
	GamePause.hold(self)
	await frames(2)
	await tap(InputScheme.INTERACT)
	await frames(3)
	assert_false(box.is_open(), "o diálogo fechou")
	assert_true(tree.paused, "mas o jogo segue pausado: outro dono ainda segura a pausa")
	GamePause.release(self)
	assert_false(tree.paused, "quando o último solta, o jogo volta")
	var temporary := Node.new()
	GamePause.hold(temporary)
	temporary.free()
	GamePause.release(self)
	assert_false(GamePause.is_paused(), "um dono que deixou de existir não prende o jogo")


func test_main_menu_lists_what_works_and_asks_for_a_new_game() -> void:
	var menu := (load(ScenePaths.MAIN_MENU) as PackedScene).instantiate() as MainMenu
	menu.acts_on_requests = false
	var requests: PackedStringArray = PackedStringArray()
	menu.new_game_requested.connect(func() -> void: requests.append("novo jogo"))
	menu.quit_requested.connect(func() -> void: requests.append("sair"))
	world.add_child(menu)
	await frames(3)
	assert_eq(
		menu.enabled_labels(),
		PackedStringArray(["Novo jogo", "Opções", "Sair"]),
		"sem salvamento, só valem Novo jogo, Opções e Sair"
	)
	assert_eq(menu.selected_id(), MainMenu.NEW_GAME, "a marca começa na primeira opção que vale")
	await _tap_ui(InputScheme.MOVE_DOWN)
	assert_eq(menu.selected_id(), MainMenu.OPTIONS, "descer pula as opções apagadas")
	await _tap_ui(MenuInput.ACCEPT)
	assert_eq(menu.level(), 1, "as Opções abrem dentro do menu principal")
	await _tap_ui(MenuInput.BACK)
	assert_eq(menu.level(), 0, "e Voltar retorna à lista")
	await _tap_ui(InputScheme.MOVE_DOWN)
	await _tap_ui(MenuInput.ACCEPT)
	assert_eq(requests, PackedStringArray(["sair"]), "Sair pede para fechar o jogo")
	await _tap_ui(InputScheme.MOVE_DOWN)
	assert_eq(menu.selected_id(), MainMenu.NEW_GAME, "a lista dá a volta")
	await _tap_ui(MenuInput.ACCEPT)
	assert_eq(requests, PackedStringArray(["sair", "novo jogo"]), "Novo jogo pede o começo do jogo")
	assert_false(tree.paused, "o menu principal não pausa nada")


func test_closed_menus_do_not_read_the_buttons() -> void:
	await frames(5)
	# Andar para baixo duas vezes e esquivar: no teclado, Espaço também é Confirmar.
	for _step: int in 2:
		await tap(InputScheme.MOVE_DOWN)
		await frames(2)
	await tap(MenuInput.ACCEPT)
	await frames(3)
	assert_false(_menus.pause.is_processing(), "a Pausa fechada não lê os botões")
	assert_false(_menus.character.is_processing(), "nem o Personagem")
	assert_true(_events.is_empty(), "nada foi escolhido num menu que ninguém vê")
	await _tap_character()
	var cursor := _menus.character.backpack_tab().cursor
	assert_eq(cursor.slot, 0, "o Personagem abre com a marca no primeiro espaço")
	await _tap_character()
	await frames(3)
	assert_false(_menus.character.is_open(), "e fecha com o mesmo botão")


func test_the_mouse_only_counts_after_the_list_is_laid_out() -> void:
	var list := MenuList.new()
	list.add(&"um", "Um")
	list.add(&"dois", "Dois")
	list.add(&"tres", "Três")
	var view := MenuListView.new()
	view.bind(list)
	var activated: PackedStringArray = PackedStringArray()
	view.activated.connect(func(id: StringName) -> void: activated.append(String(id)))
	world.add_child(view)
	# Antes do arranjo, as linhas estão empilhadas e a última fica por cima.
	var last := view.get_child(2) as MenuRow
	last.hovered.emit()
	last.clicked.emit()
	assert_eq(list.selected_id(), &"um", "recém-criada, a lista não deixa o mouse mexer na marca")
	assert_true(activated.is_empty(), "nem confirmar uma opção")
	await frames(2)
	assert_true(view.is_mouse_ready(), "um quadro depois o mouse passa a valer")
	last.hovered.emit()
	assert_eq(list.selected_id(), &"tres", "mexer o cursor marca a linha")
	last.clicked.emit()
	assert_eq(activated, PackedStringArray(["tres"]), "e o clique confirma")
	view.visible = false
	view.visible = true
	(view.get_child(0) as MenuRow).hovered.emit()
	assert_eq(list.selected_id(), &"tres", "ao reaparecer, a lista espera o arranjo de novo")
	await frames(2)
	(view.get_child(0) as MenuRow).hovered.emit()
	assert_eq(list.selected_id(), &"um", "e depois volta a aceitar o mouse")


# Esc no teclado: é ao mesmo tempo o botão de Pausa e o de Voltar.
func _tap_escape() -> void:
	press(InputScheme.PAUSE)
	press(MenuInput.BACK)
	await frames(1)
	release(InputScheme.PAUSE)
	release(MenuInput.BACK)
	await frames(1)


# Um toque rápido no botão de Personagem: o menu abre ao soltar.
func _tap_character() -> void:
	await tap(InputScheme.CHARACTER)
	await frames(2)


# Abre a Pausa e espera o menu começar a ler os botões.
func _open_pause() -> void:
	await frames(5)
	await _tap_escape()
	await frames(1)


func _tap_ui(action: StringName) -> void:
	await tap(action)
	await frames(1)
