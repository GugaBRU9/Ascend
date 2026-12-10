extends StoryCase
## O bairro aberto, depois do prólogo: a missão da comida com o Açougueiro (RF07.4), as três
## missões secundárias (RF03.4), quem volta mudado pelas escolhas do prólogo (RF13) e as
## abas Mapa e Diário.

const NEIGHBORHOOD: PackedScene = preload("res://src/places/bairro.tscn")
const WATER: StringName = &"garrafa_agua"


func test_arrival_starts_the_food_quest() -> void:
	_party_flags()
	var level := open_level(NEIGHBORHOOD)
	await frames(2)
	assert_true(Story.state.has_flag(&"missao_mercado"), "a comida vira a missão da história")
	assert_true(Story.state.has_flag(&"marco_bairro"), "chegar é um marco (save automático)")
	assert_eq(Story.objective.id, &"achar_comida", "o objetivo é o supermercado")
	assert_true(Story.objective.has_target, "com a seta até a porta dele")
	assert_eq(level.cutscene.title_text(), "Dia 2, manhã", "a manhã do dia 2")
	assert_true(Story.state.has_visited(&"bairro"), "o lugar entra no Mapa")
	var boss: Infected = level.boss()
	assert_true(boss != null, "o chefe espera no açougue")
	assert_eq(boss.data.display_name, "O Açougueiro", "o Açougueiro")
	assert_true(level.enemies.alive_count() >= 20, "o bairro está cheio deles")
	await frames(60 * 4)
	assert_eq(level.cutscene.title_text(), "", "o título sai sozinho")


func test_the_rubble_hides_fragments_to_extract() -> void:
	_party_flags()
	var level := open_level(NEIGHBORHOOD)
	await frames(2)
	var found: Array[ItemPickup] = level.rubble_fragments()
	assert_eq(found.size(), 3, "três fragmentos no entulho do bairro")
	for pickup: ItemPickup in found:
		assert_true(pickup.prompt().begins_with("Extrair"), "cada um se extrai")
	var first := found[0]
	var fragment_id := first.item.id
	first.collect_requested.emit(first, level.player)
	assert_eq(level.player.survivor.backpack.count_of(fragment_id), 1, "vai para a mochila")
	assert_eq(level.rubble_fragments().size(), 2, "e sai do chão")
	level.queue_free()
	await frames(1)
	var again := open_level(NEIGHBORHOOD)
	await frames(2)
	assert_eq(again.rubble_fragments().size(), 2, "extraído, ele não volta")


func test_the_passenger_and_the_car_man_come_back() -> void:
	_party_flags()
	Story.state.set_flag(&"passageiro_do_onibus_vivo")
	Story.state.set_flag(&"ajudou_homem_do_carro")
	var level := open_level(NEIGHBORHOOD)
	await frames(2)
	var church := level.piece("PessoaDaIgreja") as Npc
	assert_eq(church.display_name, "Dona Cida", "a passageira do ônibus está na igreja")
	assert_eq(church.dialogue, "cida", "e lembra do alarme")
	assert_eq((level.piece("Mecanico") as Npc).display_name, "Rogério", "o homem do carro")
	assert_true(level.turned_man() == null, "ninguém virado no posto")


func test_left_behind_they_are_someone_else() -> void:
	_party_flags()
	Story.state.set_flag(&"seguiu_onibus")
	Story.state.set_flag(&"deixou_homem_do_carro")
	var level := open_level(NEIGHBORHOOD)
	await frames(2)
	assert_eq((level.piece("PessoaDaIgreja") as Npc).display_name, "Seu Davi", "outra pessoa")
	assert_eq((level.piece("Mecanico") as Npc).display_name, "Marcão", "o cunhado espera")
	var turned: Infected = level.turned_man()
	assert_true(turned != null, "o homem do carro anda virado entre as bombas")
	assert_eq(turned.data.display_name, "Rogério", "é ele")
	(level.piece("PertoDoPosto") as TriggerZone).entered.emit(level.player)
	assert_true(Story.state.has_flag(&"viu_rogerio_virado"), "o grupo o reconhece")
	turned.take_damage(1000.0)
	await frames(2)
	assert_true(Story.state.has_flag(&"rogerio_descansou"), "e a história lembra")


func test_the_insulin_reaches_the_church() -> void:
	_party_flags()
	Story.state.set_flag(&"passageiro_do_onibus_vivo")
	var level := open_level(NEIGHBORHOOD)
	await frames(2)
	var church := level.piece("PessoaDaIgreja") as Npc
	church.talked.emit(level.player)
	await frames(2)
	assert_true(level.dialogue_box.is_open(), "a Dona Cida pede ajuda")
	await finish_dialogue(level, 0)
	assert_true(Story.state.has_flag(&"missao_insulina"), "aceitar começa a missão")
	assert_true(Story.state.has_met(&"cida"), "e ela entra no Diário")
	await use(level, level.piece("Geladeira") as SupplyCache)
	assert_true(level.menus.storage.is_open(), "a geladeira das vacinas é um armazém")
	assert_false(Story.state.has_flag(&"insulina_achada"), "abrir não é achar: está lá dentro")
	level.menus.storage.take_all()
	level.menus.storage.close_menu()
	assert_eq(_held(level, &"insulina"), 1, "a insulina do posto vai para a mochila")
	assert_true(Story.state.has_flag(&"insulina_achada"), "pegar, sim")
	var drinks := _held(level, &"isotonico")
	var experience := _experience(level)
	var trust := Story.state.trust_of(&"lia")
	church.talked.emit(level.player)
	await frames(2)
	assert_true(Story.state.has_flag(&"insulina_entregue"), "falar com ela entrega")
	assert_eq(_held(level, &"insulina"), 0, "a insulina sai da mochila")
	assert_eq(_held(level, &"isotonico"), drinks + 2, "ela agradece com o que tem")
	assert_true(_experience(level) > experience, "a missão dá experiência (RF09)")
	assert_eq(Story.state.trust_of(&"lia"), trust + 1, "e a Lia gosta")
	await finish_dialogue(level)
	var quest := QuestLog.find(&"insulina")
	assert_eq(QuestLog.status(quest, Story.state), QuestLog.Status.DONE, "missão concluída")


func test_an_old_save_with_the_insulin_found_gets_no_second_one() -> void:
	_party_flags()
	Story.state.set_flag(&"insulina_achada")
	var level := open_level(NEIGHBORHOOD)
	await frames(2)
	assert_true(Story.state.has_flag(&"posto_geladeira_aberta"), "o estoque conta como aberto")
	var fridge := level.piece("Geladeira") as SupplyCache
	await use(level, fridge)
	assert_eq(fridge.storage().count_of(&"insulina"), 0, "sem insulina repetida")
	level.menus.storage.close_menu()


func test_the_school_needs_three_bottles() -> void:
	_party_flags()
	var level := open_level(NEIGHBORHOOD)
	await frames(2)
	var nair := level.piece("Nair") as Npc
	nair.talked.emit(level.player)
	await frames(2)
	await finish_dialogue(level, 0)
	assert_true(Story.state.has_flag(&"missao_escola"), "a professora pede água")
	for survivor: Survivor in level.party.survivors():
		survivor.backpack.remove_item(WATER, 99)
	level.player.survivor.backpack.add(ItemCatalog.find(WATER), 2)
	nair.talked.emit(level.player)
	await frames(2)
	assert_false(Story.state.has_flag(&"escola_agua_entregue"), "duas não bastam")
	await finish_dialogue(level)
	level.player.survivor.backpack.add(ItemCatalog.find(WATER), 1)
	nair.talked.emit(level.player)
	await frames(2)
	assert_true(Story.state.has_flag(&"escola_agua_entregue"), "três, sim")
	assert_eq(_held(level, WATER), 0, "as três saem das mochilas")
	await finish_dialogue(level)


func test_the_battery_lets_marcao_drive_away() -> void:
	_party_flags()
	Story.state.set_flag(&"deixou_homem_do_carro")
	var level := open_level(NEIGHBORHOOD)
	await frames(2)
	var mechanic := level.piece("Mecanico") as Npc
	mechanic.talked.emit(level.player)
	await frames(2)
	await finish_dialogue(level, 0)
	assert_true(Story.state.has_flag(&"missao_bateria"), "ele pede a bateria")
	await use(level, level.piece("Bateria") as SupplyCache)
	assert_false(Story.state.has_flag(&"bateria_achada"), "ainda no estoque da loja")
	level.menus.storage.take_all()
	level.menus.storage.close_menu()
	assert_true(Story.state.has_flag(&"bateria_achada"), "a bateria da loja do posto")
	var trust := Story.state.trust_of(&"caio")
	mechanic.talked.emit(level.player)
	await frames(2)
	assert_true(Story.state.has_flag(&"bateria_entregue"), "entregue")
	assert_eq(Story.state.trust_of(&"caio"), trust + 1, "o Caio gosta")
	await finish_dialogue(level)
	await frames(150)
	assert_true(level.piece("Mecanico") == null, "e ele vai embora de carro")


func test_the_butcher_guards_the_cold_room() -> void:
	_party_flags()
	var level := open_level(NEIGHBORHOOD)
	await frames(2)
	var boss: Infected = level.boss()
	(level.piece("EntradaDoMercado") as TriggerZone).entered.emit(level.player)
	await frames(2)
	assert_eq(Story.objective.id, &"derrotar_o_acougueiro", "dentro do mercado, o açougue")
	(level.piece("Acougue") as TriggerZone).entered.emit(level.player)
	assert_eq(level.hud.boss_text(), "O Açougueiro", "a barra do chefe aparece")
	var cold_room := level.piece("CamaraFria") as SupplyCache
	assert_false(cold_room.enabled, "com ele vivo, a câmara fria não abre")
	assert_false((level.piece("FundoDoMercado") as RestPoint).enabled, "nem o descanso")
	boss.take_damage(10000.0)
	await frames(2)
	var talk := await play(level, 2)
	assert_true(talk.size() >= 2, "o seu Tonho e a vitória são conversas, que o jogo espera")
	assert_true(Story.state.has_flag(&"marco_acougueiro"), "derrotá-lo é um marco")
	assert_true(level.boss() == null, "o chefe sai de cena")
	assert_true(cold_room.enabled, "a câmara fria abre")
	assert_true((level.piece("FundoDoMercado") as RestPoint).enabled, "e o fundo vira descanso")
	assert_eq(Story.objective.id, &"pegar_a_comida", "o objetivo é a comida")
	var experience := _experience(level)
	await use(level, cold_room)
	level.menus.storage.take_all()
	level.menus.storage.close_menu()
	await frames(2)
	assert_true(Story.state.has_flag(&"mercado_comida"), "a comida vai para as mochilas")
	assert_true(_experience(level) > experience, "a missão da história dá experiência")
	assert_eq(Story.objective.id, &"ajudar_o_bairro", "depois, ajudar quem ficou")
	assert_true(Story.objective.has_target, "com a seta para quem pede ajuda")
	var quest := QuestLog.find(&"mercado")
	assert_eq(QuestLog.status(quest, Story.state), QuestLog.Status.DONE, "missão concluída")


func test_the_map_and_journal_tabs() -> void:
	_party_flags()
	var level := open_level(NEIGHBORHOOD)
	await frames(2)
	var menu := level.menus.character
	menu.open_tab(CharacterMenu.Tab.MAP)
	await frames(2)
	var lines := menu.tab_lines()
	assert_true(lines.has(CharacterMenu.REGION), "a região")
	assert_true(lines.has("Lugares: O bairro"), "os lugares visitados")
	assert_true(
		lines.has("O bairro. Pontos de descanso descobertos: nenhum."), "nenhum descanso ainda"
	)
	var map := menu.map_tab().map()
	assert_true(map != null and map.areas.size() > 20, "o chão do bairro desenhado")
	assert_true(map.walls.size() > 40, "com os prédios e as paredes")
	assert_true(map.labels.has("Supermercado"), "e os nomes")
	assert_true(map.has_objective, "com o objetivo marcado")
	menu.close_menu()
	await frames(10)
	level.director.discover(level.piece("Portaria") as RestPoint)
	for index: int in 30:
		Story.state.visit(StringName("lugar_%d" % index), "Um lugar comprido número %d" % index)
	(level.piece("Nair") as Npc).talked.emit(level.player)
	await frames(2)
	await finish_dialogue(level, 1)
	menu.open_tab(CharacterMenu.Tab.MAP)
	await frames(2)
	assert_true(
		menu.tab_lines().has("O bairro. Pontos de descanso descobertos: Portaria do prédio."),
		"o descanso descoberto aparece"
	)
	assert_eq(menu.map_tab().map().rest_names.size(), 1, "e no desenho")
	for line: String in menu.tab_lines():
		assert_true(line.length() <= CharacterMenu.MAX_LINE_LENGTH, "nenhuma linha alarga o menu")
	var places := ""
	for line: String in menu.tab_lines():
		if line.begins_with("Lugares: "):
			places = line
	assert_true(places.begins_with("Lugares: …"), "com muitos lugares, os antigos viram …")
	assert_true(places.ends_with("número 29"), "e ficam os mais recentes")
	menu.close_menu()
	await frames(10)
	menu.open_tab(CharacterMenu.Tab.JOURNAL)
	await frames(2)
	lines = menu.tab_lines()
	assert_true(
		lines.has("  História · Comida para o grupo: Entrar no supermercado da praça."),
		"o Diário mostra a missão com o passo atual"
	)
	assert_true(lines.has("Pessoas: Caio, Lia, Professora Nair"), "e quem ele conheceu")
	menu.close_menu()


# Quantas unidades do item há nas mochilas do grupo.
func _held(level: GameLevel, item_id: StringName) -> int:
	var count := 0
	for survivor: Survivor in level.party.survivors():
		count += survivor.backpack.count_of(item_id)
	return count


func _experience(level: GameLevel) -> int:
	var evolution := level.player.evolution
	return evolution.level * 100000 + evolution.xp


func _party_flags() -> void:
	Story.state.set_flag(&"grupo_caio")
	Story.state.set_flag(&"grupo_lia")
