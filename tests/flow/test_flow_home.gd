extends StoryCase
## A volta para casa, na cena 7: o Pipoca que vira, o portão, a Dona Zélia que o
## protagonista não consegue atacar e a barricada com os móveis pesados empurrados (MV09 e
## SB10).

const STREET: PackedScene = preload("res://src/places/rua_de_casa_tarde.tscn")
const HALL: PackedScene = preload("res://src/places/predio_tarde.tscn")
const HOME: PackedScene = preload("res://src/places/apartamento_tarde.tscn")
const HOME_SCRIPT: GDScript = preload("res://src/places/apartamento_tarde.gd")
## Da recusa do ataque até a porta da Dona Zélia bater (as falas e a caminhada), com folga.
const ZELIA_FRAMES: int = 480


func test_calling_pipoca_makes_him_turn() -> void:
	_party_flags()
	var level := open_level(STREET)
	await frames(2)
	assert_eq(Story.objective.id, &"chegar_ao_portao", "o objetivo é o portão")
	(level.piece("Pipoca") as Npc).talked.emit(level.player)
	assert_true(Story.state.has_flag(&"chamou_o_pipoca"), "o nome dele foi chamado")
	var talk := await play(level, 70)
	assert_true(talk.has("Caio: O PORTÃO! CORRE!"), "ele se vira numa conversa, antes do ataque")
	assert_true(level.dog() != null, "ele vira um infectado")
	assert_true(level.piece("Pipoca") == null, "o cachorro de antes sai de cena")
	assert_eq(level.enemies.alive_count(), 1, "e vem atrás do grupo")


func test_passing_by_pipoca_also_turns_him_and_the_gate_leads_upstairs() -> void:
	_party_flags()
	var level := open_level(STREET)
	await frames(2)
	var asked: Array[StringName] = []
	level.place_change_requested.connect(
		func(place: StringName, entry: StringName) -> void: asked.append_array([place, entry])
	)
	(level.piece("PertoDoPipoca") as TriggerZone).entered.emit(level.player)
	await play(level, 70)
	assert_true(level.has_turned(), "sem ninguém chamar, ele vira quando o grupo passa")
	(level.piece("Portao") as Interactable).interact(level.player)
	await play(level, 200)
	assert_eq(
		asked, [&"predio_tarde", &"escada"] as Array[StringName], "o portão tranca e leva acima"
	)


func test_zelia_cannot_be_attacked_and_lia_steps_in() -> void:
	_party_flags()
	var level := open_level(HALL)
	await frames(2)
	var door := level.piece("PortaDoApartamento") as Exit
	assert_false(door.is_open(), "a porta de casa espera")
	(level.piece("PertoDaZelia") as TriggerZone).entered.emit(level.player)
	assert_false(level.player.combat_enabled, "o jogo tira o ataque")
	assert_true(shown_line(level).begins_with("Zélia: (Vira."), "ela se vira, numa conversa")
	await finish_dialogue(level)
	await tap(InputScheme.ATTACK)
	var talk := await play(level, ZELIA_FRAMES)
	assert_eq(talk.count("Você: Eu não consigo."), 1, "a recusa vira uma fala, uma vez só")
	assert_true(Story.state.has_flag(&"zelia_trancada"), "a Lia a empurra e o Caio bate a porta")
	assert_false((level.piece("Zelia") as Npc).visible, "ela fica no apartamento dela")
	assert_true(level.player.combat_enabled, "o ataque volta")
	assert_true(level.cutscene.has_control(), "e o controle também")
	assert_true(door.is_open(), "a porta de casa libera")
	assert_true(Story.state.has_flag(&"marco_dona_zelia"), "é um marco")


func test_pushing_moves_heavy_furniture_slowly() -> void:
	var player := spawn_player(Vector2(5.0, 5.0))
	var furniture := _furniture(Vector2(6.2, 5.0), 2)
	await frames(2)
	var start := position_m(furniture)
	press(InputScheme.MOVE_RIGHT)
	await frames(40)
	assert_true(player.is_pushing(), "encostado e segurando a direção, ele empurra")
	await frames(80)
	release(InputScheme.MOVE_RIGHT)
	var moved := position_m(furniture).x - start.x
	assert_true(moved > 1.4 and moved < 2.1, "o móvel anda devagar, a 1 m/s (%.2f m)" % moved)
	assert_almost(position_m(furniture).y, start.y, "só ao longo de um eixo", 0.01)
	await frames(10)
	assert_false(player.is_pushing(), "soltando a direção, para de empurrar")


func test_companions_nearby_help_to_push() -> void:
	var player := spawn_player(Vector2(5.0, 5.0))
	var furniture := _furniture(Vector2(8.0, 5.0), 3)
	assert_almost(furniture.push_speed(1.0, 0.25), 1.0, "sem grupo, empurra sozinho", 0.001)
	var party := spawn_party(player)
	furniture.helpers_near = party.standing_near
	party.add_companion(companion_data("res://data/companions/caio.tres"), Vector2(8.0, 6.4))
	party.add_companion(companion_data("res://data/companions/lia.tres"), Vector2(20.0, 5.0))
	assert_eq(furniture.helpers(), 1, "só quem está perto ajuda")
	assert_almost(furniture.push_speed(1.0, 0.25), 1.25, "cada ajudante soma", 0.001)


func test_the_barricade_needs_the_three_heavy_pieces() -> void:
	_party_flags()
	var level := open_level(HOME)
	await frames(2)
	assert_eq(shown_line(level), "Caio: A porta não aguenta. Bora tapar com o que der.", "chegando")
	await finish_dialogue(level)
	var barricade: Barricade = level.barricade()
	assert_eq(Story.objective.id, &"montar_a_barricada", "o objetivo é a barricada")
	assert_eq(
		Story.objective.text,
		"Empurre contra a porta: o sofá, a mesa, a geladeira.",
		"diz quais móveis faltam"
	)
	assert_eq(barricade.weight(), 0, "nada na frente da porta")
	assert_eq(
		(level.piece("Relogio") as PointOfInterest).comment.left(15),
		"Parado em 10h00",
		"o relógio da sala parou"
	)
	# A mesa, empurrada de verdade: de cima dela, para baixo.
	var table := level.piece("MesaDaCozinha") as PushableFurniture
	level.player.global_position = Vector2(14.0, 6.95) * GameConfig.PX_PER_M
	level.player.reset_physics_interpolation()
	for member: Companion in level.party.members():
		member.global_position = Vector2(2.0, 2.0) * GameConfig.PX_PER_M
		member.reset_physics_interpolation()
	press(InputScheme.MOVE_DOWN)
	await frames(150)
	release(InputScheme.MOVE_DOWN)
	assert_true(barricade.pieces_inside().has(table), "a mesa chegou à porta")
	assert_false(barricade.is_complete(), "só a mesa não segura a porta")
	await frames(1)
	assert_eq(
		Story.objective.text,
		"Empurre contra a porta: o sofá, a geladeira.",
		"a mesa sai da lista do que falta"
	)
	var sofa := (level.piece("Sofa") as Node2D).global_position / GameConfig.PX_PER_M
	assert_vector_almost(Story.objective.target_m, sofa, "a seta vai para o próximo", 0.01)
	for piece_name: String in ["Sofa", "Geladeira"]:
		var furniture := level.piece(piece_name) as PushableFurniture
		furniture.global_position = (
			barricade.global_position + Vector2(-64.0 if piece_name == "Sofa" else 72.0, 0.0)
		)
		furniture.moved.emit()
	assert_true(barricade.is_complete(), "com o sofá e a geladeira, a barricada fica pronta")
	assert_almost(barricade.hold_time(), 9.0 * 20.0, "aguenta pelo peso dos móveis", 0.01)
	assert_true(Story.state.has_flag(&"marco_barricada"), "a barricada pronta é um marco")
	await frames(60 * 4)
	assert_true(level.dialogue_box.is_open(), "a Lia fala da água")
	await finish_dialogue(level)
	assert_eq(level.stage(), HOME_SCRIPT.Stage.WATER, "a noite segue com a água")
	assert_eq(Story.objective.id, &"agua_pegar_recipientes", "a água começa por pegar recipientes")
	assert_true((level.piece("Torneira") as Interactable).enabled, "a torneira libera")


func _furniture(at_m: Vector2, weight: int) -> PushableFurniture:
	var furniture := PushableFurniture.new()
	furniture.size_m = Vector2(1.0, 1.0)
	furniture.weight = weight
	furniture.position = at_m * GameConfig.PX_PER_M
	world.add_child(furniture)
	return furniture


func _party_flags() -> void:
	Story.state.set_flag(&"grupo_caio")
	Story.state.set_flag(&"grupo_lia")
	# Nesta altura do prólogo, ele já pegou o pé de cabra no estacionamento.
	Story.state.set_flag(Crowbar.FLAG)
