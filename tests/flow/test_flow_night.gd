extends StoryCase
## A primeira noite, na cena 8, e a abertura da cena 9: a torneira que seca (a pia e a
## bacia viram água guardada), a cozinha guiada (a geladeira com comida, o fogão e guardar
## o que sobrou), o jantar como o primeiro descanso (salva e gasta água e comida), a
## queimadura da Lia, a conversa, a mancha no braço, as batidas e o amanhecer com a porta
## que leva de volta ao corredor.

const HOME: PackedScene = preload("res://src/places/apartamento_tarde.tscn")
const HOME_SCRIPT: GDScript = preload("res://src/places/apartamento_tarde.gd")
## A mancha: as pausas entre as duas conversas, com folga.
const STAIN_FRAMES: int = 60 * 18
## O amanhecer: o escuro, o letreiro e a abertura da cena 9, com folga.
const DAWN_FRAMES: int = 60 * 16


func test_the_tap_runs_dry_while_filling() -> void:
	var level := _home_after(&"marco_barricada")
	await frames(2)
	assert_eq(level.stage(), HOME_SCRIPT.Stage.WATER, "depois da barricada, a água")
	var tap: WaterTap = level.tap()
	var before := tap.water_left
	var water_before := _group_water(level)
	for cache_name: String in ["Panelas", "Balde", "PanelaDePressao"]:
		(level.piece(cache_name) as Interactable).interact(level.player)
	assert_eq(
		_group_water(level), water_before, "panelas e balde saem vazios, para encher na torneira"
	)
	(level.piece("PiaDaCozinha") as Interactable).interact(level.player)
	(level.piece("Bacia") as Interactable).interact(level.player)
	assert_eq(tap.water_left, before - 6, "a pia e a bacia levam três porções cada")
	assert_true(Story.state.has_flag(&"encheu_a_pia"), "a pia fica cheia")
	assert_false((level.piece("Bacia") as Interactable).enabled, "a bacia, uma vez só")
	tap.take(tap.water_left)
	assert_true(tap.is_dry(), "a caixa do prédio acaba")
	assert_true(Story.state.has_flag(&"marco_agua"), "secar é um marco")
	assert_eq(level.stage(), HOME_SCRIPT.Stage.KITCHEN, "e vem a cozinha")
	assert_eq(
		Story.state.storage(&"casa_agua").water(), 6, "a pia e a bacia viram água guardada em casa"
	)
	assert_false(level.home_point().enabled, "o descanso de casa só abre no jantar")


func test_the_kitchen_teaches_the_fridge_and_the_stove() -> void:
	var level := _home_after(&"marco_agua")
	await frames(2)
	assert_eq(level.stage(), HOME_SCRIPT.Stage.KITCHEN, "depois da água, a cozinha")
	assert_eq(Story.objective.id, &"cozinha_pegar", "primeiro: pegar na geladeira")
	assert_true(Story.objective.has_target, "com a seta")
	var fridge := level.piece("Armazem") as SupplyCache
	var shelves := level.menus.storage
	await use(level, fridge)
	assert_true(shelves.is_open(), "a geladeira abre como armazém")
	assert_true(shelves.tip_text().contains("["), "na primeira vez, a dica com os botões")
	var box := fridge.storage()
	assert_eq(
		[box.count_of(&"pao"), box.count_of(&"manteiga"), box.count_of(&"ovo")],
		[2, 1, 3],
		"a geladeira tem comida de verdade"
	)
	assert_eq(box.count_of(&"leite"), 1, "e leite")
	for item_id: StringName in [&"ovo", &"manteiga"]:
		assert_true(shelves.take(_slot_of(box, item_id)) > 0, "pega %s" % item_id)
	shelves.close_menu()
	await frames(2)
	assert_eq(Story.objective.id, &"cozinha_cozinhar", "com os ovos na mão: o fogão")
	var stove := level.piece("Fogao") as CraftStation
	await use(level, stove)
	var crafting := level.menus.crafting
	assert_true(crafting.is_open(), "o fogão de casa abre a tela de crafting")
	assert_true(crafting.tip_text().contains("errar não gasta nada"), "errar não gasta, aqui")
	crafting.toggle(&"ovo")
	crafting.toggle(&"manteiga")
	assert_true(crafting.combine().is_made(), "a frigideira já está no fogão")
	assert_eq(level.player.survivor.backpack.count_of(&"ovo_frito_manteiga"), 1, "um prato")
	crafting.close_menu()
	await frames(2)
	assert_true(Story.state.has_flag(&"cozinhou_no_fogao"), "cozinhar é um passo")
	assert_eq(Story.objective.id, &"cozinha_guardar", "depois: guardar o que sobrou")
	await use(level, fridge)
	var backpack := level.player.survivor.backpack
	assert_true(shelves.store(_slot_of(backpack, &"ovo_frito_manteiga")) > 0, "guarda o prato")
	shelves.close_menu()
	await frames(3)
	assert_true(Story.state.has_flag(&"marco_cozinha"), "a cozinha está feita")
	assert_eq(level.stage(), HOME_SCRIPT.Stage.DINNER, "e vem o jantar")
	assert_eq(Story.objective.id, &"jantar", "o objetivo é o jantar")
	assert_true(level.home_point().enabled, "no ponto de descanso de casa")


func test_the_dinner_is_the_first_rest() -> void:
	var level := _home_after(&"marco_cozinha")
	Session.slot = 0
	await frames(2)
	var state := Story.state
	var water := state.storage(&"casa_agua")
	var fridge := state.storage(&"casa_geladeira")
	water.add(ItemCatalog.find(&"agua_da_pia"))
	fridge.add(ItemCatalog.find(&"ovo_frito_manteiga"))
	fridge.add(ItemCatalog.find(&"pao"), 2)
	var bags_food := 0
	for survivor: Survivor in level.party.survivors():
		bags_food += survivor.backpack.food()
	var point: RestPoint = level.home_point()
	assert_true(level.menus.open_rest(point), "o jantar é o ponto de descanso de casa")
	level.menus.rest.list().select_id(RestMenu.REST)
	level.menus.rest.confirm(RestMenu.REST)
	assert_eq(water.water(), 0, "a água da pia conta como água de verdade")
	assert_eq(fridge.food(), 1, "três porções de comida saem da geladeira")
	var bags_after := 0
	for survivor: Survivor in level.party.survivors():
		bags_after += survivor.backpack.food()
	assert_eq(bags_after, bags_food, "e nada das mochilas")
	assert_true(state.has_flag(&"marco_jantar"), "o jantar é um marco")
	assert_true(Session.store.has(0), "e o descanso salva o jogo")
	var game := Session.store.read(0, PackedStringArray())
	var flags: Array = game.story.get("flags", [])
	assert_true(flags.has("marco_jantar"), "o save já sai com o jantar")
	level.menus.rest.close_menu()
	assert_eq(level.stage(), HOME_SCRIPT.Stage.TALK, "e o grupo senta para conversar")
	assert_eq(Story.objective.id, &"sentar_com_o_grupo", "o objetivo é sentar")
	assert_false(point.shared_meal, "depois do jantar, descansar não é refeição")


func test_without_food_for_three_the_dinner_waits() -> void:
	var level := _home_after(&"marco_cozinha")
	await frames(2)
	for survivor: Survivor in level.party.survivors():
		survivor.backpack.clear()
	level.menus.open_rest(level.home_point())
	level.menus.rest.list().select_id(RestMenu.REST)
	level.menus.rest.confirm(RestMenu.REST)
	assert_false(Story.state.has_flag(&"marco_jantar"), "sem comida e água, não há jantar")
	assert_eq(level.stage(), HOME_SCRIPT.Stage.DINNER, "o jantar continua o objetivo")
	level.menus.rest.close_menu()


func test_lia_arrives_with_her_hands_burned() -> void:
	var level := _home_after(&"marco_barricada")
	await frames(2)
	var lia := level.party.member(&"lia")
	assert_true(lia.survivor.injuries.has(Injury.Kind.BURN), "a queimadura da maçaneta é real")
	level.player.survivor.backpack.add(ItemCatalog.find(&"pomada_queimadura"))
	assert_true(
		ItemUse.treatable_injuries(level.party.survivors()) > 0, "a pomada da farmácia a trata"
	)
	lia.survivor.injuries.remove(Injury.Kind.BURN)
	level.queue_free()
	await frames(1)
	var again := open_level(HOME)
	await frames(2)
	var same := again.party.member(&"lia")
	assert_false(same.survivor.injuries.has(Injury.Kind.BURN), "tratada, ela não queima de novo")


func test_the_talk_the_stain_and_the_dawn() -> void:
	var level := _home_after(&"marco_jantar")
	await frames(2)
	var sit := level.piece("Sentar") as Interactable
	sit.interact(level.player)
	await frames(2)
	assert_true(level.dialogue_box.is_open(), "a conversa da noite")
	await finish_dialogue(level, 0, 80)
	await frames(2)
	assert_true(Story.state.has_flag(&"conversa_da_noite"), "a conversa acabou")
	assert_eq(level.stage(), HOME_SCRIPT.Stage.NIGHT, "é noite")
	assert_eq(Story.objective.id, &"lavar_os_bracos", "o objetivo é lavar os braços")
	var refused := await use(level, sit)
	assert_eq(refused, PackedStringArray(["Você: Antes, lavar esse braço."]), "antes, o braço")
	assert_false(Story.state.has_flag(&"marco_amanhecer"), "antes da mancha, a noite não passa")
	(level.piece("PiaDoBanheiro") as Interactable).interact(level.player)
	var stain := await play(level, STAIN_FRAMES)
	assert_true(stain.has("Você: (Abaixa a manga.)"), "a mancha é lida em conversas")
	assert_true(Story.state.has_flag(&"mancha_no_braco"), "a mancha no antebraço")
	assert_eq(Story.objective.id, &"passar_a_noite", "o objetivo é passar a noite")
	assert_eq(
		(level.piece("Cama") as PointOfInterest).comment,
		"Não dá pra dormir com isso.",
		"as batidas não deixam dormir"
	)
	sit.interact(level.player)
	await play(level, DAWN_FRAMES)
	assert_true(Story.state.has_flag(&"marco_amanhecer"), "amanhece")
	assert_eq(level.stage(), HOME_SCRIPT.Stage.MORNING, "é a manhã do dia 1")
	assert_true(level.cutscene.has_control(), "o controle volta")
	var door := level.piece("PortaDeSaida") as Exit
	assert_true(door.is_open(), "a porta abre")
	assert_eq(door.target_place, &"predio_manha", "para o corredor da manhã")
	assert_eq(Story.objective.id, &"buscar_remedios", "o objetivo é a farmácia")
	assert_false(level.barricade().is_complete(), "os móveis saíram da frente da porta")


func test_loading_the_morning_skips_the_night() -> void:
	var level := _home_after(&"marco_amanhecer")
	await frames(2)
	assert_eq(level.stage(), HOME_SCRIPT.Stage.MORNING, "o save da manhã volta na manhã")
	assert_true((level.piece("PortaDeSaida") as Exit).is_open(), "com a porta aberta")
	assert_true(level.cutscene.has_control(), "sem repetir a abertura")


func _slot_of(box: Backpack, item_id: StringName) -> int:
	for slot: int in Backpack.SLOTS:
		var stack := box.stack_at(slot)
		if stack != null and stack.item.id == item_id:
			return slot
	return -1


func _group_water(level: GameLevel) -> int:
	var water := 0
	for survivor: Survivor in level.party.survivors():
		water += survivor.backpack.water()
	return water


# O apartamento à tarde com o grupo e a história até o marco `milestone` (os anteriores
# também, como no jogo).
func _home_after(milestone: StringName) -> GameLevel:
	var order: Array[StringName] = [
		&"marco_barricada", &"marco_agua", &"marco_cozinha", &"marco_jantar", &"marco_amanhecer"
	]
	Story.state.set_flag(&"grupo_caio")
	Story.state.set_flag(&"grupo_lia")
	Story.state.set_flag(&"marco_em_casa")
	for flag: StringName in order:
		Story.state.set_flag(flag)
		if flag == milestone:
			break
	if milestone == &"marco_amanhecer":
		Story.state.set_flag(&"conversa_da_noite")
		Story.state.set_flag(&"mancha_no_braco")
	return open_level(HOME)


func test_the_kitchen_steps_never_lock() -> void:
	var steps: Dictionary = HOME_SCRIPT.KitchenStep
	var step := func(cooked: bool, stored: bool, ingredient: bool) -> int:
		return HOME_SCRIPT.kitchen_step(cooked, stored, ingredient)
	assert_eq(step.call(false, false, false), steps["TAKE"], "sem ingrediente: a geladeira")
	assert_eq(step.call(false, false, true), steps["COOK"], "com ovo na mão: o fogão")
	assert_eq(step.call(false, true, true), steps["COOK"], "guardar antes também vale")
	assert_eq(step.call(true, false, false), steps["STORE"], "cozinhado: guardar")
	assert_eq(step.call(true, true, false), steps["DONE"], "os dois: pronto")


func test_the_water_steps_say_what_is_left() -> void:
	var step := func(has: bool, empty: bool, sink: bool, basin: bool) -> int:
		return HOME_SCRIPT.water_step(has, empty, sink, basin)
	var steps: Dictionary = HOME_SCRIPT.WaterStep
	assert_eq(
		step.call(false, false, false, false), steps["GET_CONTAINERS"], "sem recipiente: pegar"
	)
	assert_eq(step.call(true, true, false, false), steps["FILL_CONTAINERS"], "vazio na mão: encher")
	assert_eq(step.call(true, false, false, false), steps["FILL_SINK"], "cheios: a pia")
	assert_eq(step.call(true, false, true, false), steps["FILL_BASIN"], "depois, a bacia")
	assert_eq(step.call(true, false, true, true), steps["MORE_CONTAINERS"], "e mais, até secar")
	var level := _home_after(&"marco_barricada")
	await frames(2)
	assert_eq(Story.objective.id, &"agua_pegar_recipientes", "a água começa pelos recipientes")
	(level.piece("Balde") as Interactable).interact(level.player)
	await frames(2)
	assert_eq(Story.objective.id, &"agua_encher_recipientes", "com o balde vazio: a torneira")
	assert_true(Story.objective.has_target, "com a seta")
