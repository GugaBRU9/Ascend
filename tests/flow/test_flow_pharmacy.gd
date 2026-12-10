extends StoryCase
## A cena 9: o corredor e a rua de manhã, a coleta na farmácia, a escolha dos saqueadores
## (entregar, negociar ou resistir), a horda, a fuga pelo estoque e o Caio arranhado no
## beco.

const HALL: PackedScene = preload("res://src/places/predio_manha.tscn")
const STREET: PackedScene = preload("res://src/places/rua_de_casa_manha.tscn")
const PHARMACY: PackedScene = preload("res://src/places/farmacia.tscn")
const DIALOGUE: StringName = &"saqueadores"
## A caminhonete chega e os saqueadores entram, com folga.
const ENGINE_FRAMES: int = 60 * 6
## Os saqueadores saem, o Caio grita "Fundos!" e a horda chega, com folga.
const LEAVE_FRAMES: int = 60 * 10


func test_the_morning_hall_and_street_lead_to_the_pharmacy() -> void:
	_party_flags()
	var hall := open_level(HALL)
	await frames(2)
	assert_eq(Story.objective.id, &"buscar_remedios", "o objetivo é a farmácia")
	assert_true(hall.piece("Zelia") == null, "a Dona Zélia não está no corredor")
	var stairs := hall.piece("DescerEscada") as Exit
	assert_eq(stairs.target_place, &"rua_de_casa_manha", "a escada leva à rua de manhã")
	hall.queue_free()
	await frames(2)
	var street := open_level(STREET)
	await frames(2)
	assert_eq(street.wanderers().alive(), 3, "três infectados perto do ponto")
	assert_true(street.piece("Pipoca") == null, "o Pipoca não está no portão")
	var pharmacy := street.piece("Farmacia") as Exit
	assert_eq(pharmacy.target_place, &"farmacia", "a farmácia da esquina")
	assert_true(position_m(pharmacy).y > 9.0, "pelo outro lado da rua")


func test_three_shelves_bring_the_looters_and_a_backpack_goes() -> void:
	var level := _pharmacy()
	await frames(2)
	assert_eq(
		await read_dialogue(level),
		PackedStringArray(["Você: A porta de vidro estourada. Alguém chegou antes."]),
		"chegando, um comentário"
	)
	assert_eq(Story.objective.id, &"pegar_suprimentos", "o objetivo é pegar o que der")
	var shelves := level.menus.storage
	for cache_name: String in ["Analgesicos", "Curativos"]:
		await use(level, level.piece(cache_name) as Interactable)
		assert_true(shelves.is_open(), "cada prateleira abre como armazém")
		shelves.take_all()
		shelves.close_menu()
		await frames(1)
	assert_false(level.engine_started(), "duas prateleiras ainda dão tempo")
	await use(level, level.piece("Mascaras") as Interactable)
	assert_false(level.engine_started(), "o motor espera a tela da terceira fechar")
	shelves.take_all()
	shelves.close_menu()
	await frames(2)
	assert_true(level.engine_started(), "na terceira, um motor")
	assert_eq(
		level.player.survivor.backpack.count_of(&"mascara_pff2"), 0, "as máscaras vão para o rosto"
	)
	assert_true(Story.state.has_flag(&"usando_pff2"), "uma para cada um do grupo")
	var asked := func() -> bool: return not level.dialogue_box.choice_texts().is_empty()
	var engine := await play_until(level, asked, ENGINE_FRAMES)
	assert_true(engine.has("Lia: Shh. Um motor."), "a Lia ouve o motor, numa conversa")
	assert_true(level.dialogue_box.is_open(), "os saqueadores pedem as mochilas")
	await finish_dialogue(level, 0)
	assert_true(Story.state.chose(DIALOGUE, &"a_minha"), "entregou a própria mochila")
	assert_true(level.player.survivor.backpack.is_empty(), "e ela vai embora")
	assert_true(Story.state.has_flag(&"marco_saqueadores"), "a escolha é um marco")
	# No estoque, longe da porta, para a horda não pegar o protagonista no teste.
	level.player.global_position = Vector2(17.0, 17.6) * GameConfig.PX_PER_M
	level.player.reset_physics_interpolation()
	var leaving := await play(level, LEAVE_FRAMES)
	assert_true(leaving.has("Garoto: Espera! ESPERA!"), "a caminhonete arranca sem o garoto")
	assert_eq(
		leaving[leaving.size() - 1],
		"Caio: Fundos! Toda farmácia tem porta nos fundos!",
		"e o Caio grita, antes de o controle voltar"
	)
	assert_true(level.piece("PortaDosFundos") == null, "a porta dos fundos abre")
	assert_true(level.piece("Garoto") == null, "o garoto é alcançado")
	assert_eq(level.horde().size(), 2, "a horda vem de dois lados")
	assert_eq(Story.objective.id, &"fugir_pelos_fundos", "o objetivo é fugir pelos fundos")
	assert_true(level.cutscene.has_control(), "o controle volta")
	assert_true(level.party.member(&"caio").is_guiding(), "o Caio vai na frente")


func test_negotiating_depends_on_caio() -> void:
	var level := _pharmacy()
	await frames(2)
	var you := level.player.survivor
	var lia := level.party.member(&"lia").survivor
	you.backpack.add(ItemCatalog.find(&"garrafa_agua"), 2)
	you.backpack.add(ItemCatalog.find(&"analgesico"), 1)
	lia.backpack.add(ItemCatalog.find(&"gaze"), 1)
	lia.backpack.add(ItemCatalog.find(&"atadura"), 1)
	lia.backpack.add(ItemCatalog.find(&"soro"), 1)
	Story.state.record_choice(DIALOGUE, &"negociar")
	level.call("_resolve_looters")
	assert_true(Story.state.has_flag(&"saqueadores_levaram_agua"), "o Caio convence")
	assert_eq(you.backpack.water(), 0, "levam só a água")
	assert_eq(you.backpack.count_of(&"analgesico"), 1, "o remédio fica")
	# Com a confiança baixa, eles levam a mochila mais cheia: a da Lia.
	Story.state.add_trust(&"caio", -4)
	level.call("_resolve_looters")
	assert_true(lia.backpack.is_empty(), "sem confiança, a mais cheia vai embora")
	assert_eq(you.backpack.count_of(&"analgesico"), 1, "a outra fica")


func test_resisting_brings_a_bigger_horde_sooner() -> void:
	var level := _pharmacy()
	await frames(2)
	Story.state.record_choice(DIALOGUE, &"resistir")
	level.call("_resolve_looters")
	assert_true(Story.state.has_flag(&"saqueadores_tiro"), "o garoto atira")
	assert_true((level.piece("Tiro") as NoiseSource).is_active(), "o tiro faz barulho")
	level.call("_looters_leave")
	await play(level, 60 * 4)
	assert_eq(level.horde().size(), 3, "a horda vem de três lados")
	var total := 0
	for group: Horde in level.horde():
		total += group.members.size()
	assert_eq(total, 24, "e maior")


func test_the_alley_grab_scratches_caio() -> void:
	_party_flags()
	Story.state.set_flag(&"saqueadores_partiram")
	var level := open_level(PHARMACY)
	await frames(2)
	assert_true(level.piece("PortaDosFundos") == null, "voltando à fuga, os fundos estão abertos")
	var exit := level.piece("SaidaDoBeco") as Exit
	assert_false(exit.is_open(), "o beco espera")
	var caio := level.party.member(&"caio")
	for member: Node2D in [level.player, caio]:
		member.global_position = Vector2(9.0, 20.4) * GameConfig.PX_PER_M
		member.reset_physics_interpolation()
	(level.piece("Beco") as TriggerZone).entered.emit(level.player)
	await play(level, 60)
	var grabber: Infected = level.grabber()
	assert_true(grabber != null, "um infectado agarra o braço do Caio")
	assert_eq(Story.objective.id, &"salvar_o_caio", "o objetivo é tirar ele de cima")
	assert_false(caio.fights, "a luta é do protagonista")
	grabber.take_damage(1000.0)
	await frames(2)
	assert_true(Story.state.has_flag(&"caio_arranhado"), "o Caio fica arranhado")
	assert_true(caio.survivor.injuries.has(Injury.Kind.SCRATCH), "três arranhões no antebraço")
	assert_true(caio.fights, "os companheiros voltam a lutar")
	assert_true(exit.is_open(), "o grupo corre pelo beco")
	assert_eq(exit.target_place, &"rua_de_casa_cerco", "de volta para casa, na cena 10")


func _pharmacy() -> GameLevel:
	_party_flags()
	return open_level(PHARMACY)


func _party_flags() -> void:
	Story.state.set_flag(&"grupo_caio")
	Story.state.set_flag(&"grupo_lia")
