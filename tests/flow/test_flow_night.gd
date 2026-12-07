extends FlowCase
## A primeira noite, na cena 8, e a abertura da cena 9: a torneira que seca, o jantar de
## pão com manteiga, a conversa, a mancha no braço, as batidas e o amanhecer com a porta
## que leva de volta ao corredor.

const HOME: PackedScene = preload("res://src/places/apartamento_tarde.tscn")
const HOME_SCRIPT: GDScript = preload("res://src/places/apartamento_tarde.gd")
## A mancha: três falas de 3 s e as pausas, com folga.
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
	assert_eq(level.stage(), HOME_SCRIPT.Stage.DINNER, "e vem o jantar")
	assert_true((level.piece("Sobras") as Interactable).enabled, "as sobras liberam")


func test_dinner_is_bread_and_butter_for_three() -> void:
	var level := _home_after(&"marco_agua")
	await frames(2)
	(level.piece("Sobras") as Interactable).interact(level.player)
	var bread := 0
	var butter := 0
	for survivor: Survivor in level.party.survivors():
		bread += survivor.backpack.count_of(&"pao")
		butter += survivor.backpack.count_of(&"manteiga")
	assert_eq([bread, butter], [3, 3], "pão e manteiga para três")
	level.player.survivor.backpack.add(ItemCatalog.find(&"pao_com_manteiga"), 2)
	await frames(40)
	assert_false(Story.state.has_flag(&"marco_jantar"), "dois não bastam")
	level.player.survivor.backpack.add(ItemCatalog.find(&"pao_com_manteiga"), 1)
	await frames(40)
	assert_true(Story.state.has_flag(&"marco_jantar"), "com três, o jantar está pronto")
	assert_eq(level.stage(), HOME_SCRIPT.Stage.TALK, "e o grupo senta para conversar")
	assert_eq(Story.objective.id, &"sentar_com_o_grupo", "o objetivo é sentar")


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
	sit.interact(level.player)
	assert_false(Story.state.has_flag(&"marco_amanhecer"), "antes da mancha, a noite não passa")
	(level.piece("PiaDoBanheiro") as Interactable).interact(level.player)
	await frames(STAIN_FRAMES)
	assert_true(Story.state.has_flag(&"mancha_no_braco"), "a mancha no antebraço")
	assert_eq(Story.objective.id, &"passar_a_noite", "o objetivo é passar a noite")
	assert_eq(
		(level.piece("Cama") as PointOfInterest).comment,
		"Não dá pra dormir com isso.",
		"as batidas não deixam dormir"
	)
	sit.interact(level.player)
	await frames(DAWN_FRAMES)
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


func _group_water(level: GameLevel) -> int:
	var water := 0
	for survivor: Survivor in level.party.survivors():
		water += survivor.backpack.water()
	return water


# O apartamento à tarde com o grupo e a história até o marco `milestone` (os anteriores
# também, como no jogo).
func _home_after(milestone: StringName) -> GameLevel:
	var order: Array[StringName] = [
		&"marco_barricada", &"marco_agua", &"marco_jantar", &"marco_amanhecer"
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
