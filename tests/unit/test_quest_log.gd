extends TestCase
## As missões (RF02 e RF03.4): os arquivos de `data/quests` são lidos e válidos, e o pé de
## cada missão sai só dos marcos da história.


func test_every_quest_file_is_loaded() -> void:
	var quests := QuestLog.all()
	assert_eq(quests.size(), QuestLog.PATHS.size(), "todos os arquivos viram missões")
	var main := 0
	for quest: QuestData in quests:
		assert_eq(quest.validate().size(), 0, "%s é válida" % quest.id)
		assert_true(QuestLog.find(quest.id) == quest, "%s é achada pelo id" % quest.id)
		if quest.main:
			main += 1
	assert_eq(main, 1, "uma missão da história no bairro")
	assert_eq(QuestLog.side_total(), 3, "e três secundárias (MVP)")
	assert_true(QuestLog.find(&"nao_existe") == null, "um id desconhecido não acha nada")


func test_the_quest_folder_matches_the_list() -> void:
	var listed := 0
	for file_name: String in DirAccess.get_files_at("res://data/quests"):
		if not file_name.ends_with(".tres"):
			continue
		listed += 1
		var path := "res://data/quests/" + file_name
		assert_true(QuestLog.PATHS.has(path), "%s está na lista" % file_name)
	assert_eq(listed, QuestLog.PATHS.size(), "e a lista não tem arquivos a mais")


func test_status_and_steps_follow_the_story() -> void:
	var state := StoryState.new()
	var quest := QuestLog.find(&"insulina")
	assert_eq(QuestLog.status(quest, state), QuestLog.Status.NOT_STARTED, "sem aceitar, nada")
	assert_eq(QuestLog.current_step(quest, state), "", "e sem passo")
	state.set_flag(&"missao_insulina")
	assert_eq(QuestLog.status(quest, state), QuestLog.Status.ACTIVE, "aceita, em curso")
	assert_eq(QuestLog.current_step(quest, state), quest.step_texts[0], "no primeiro passo")
	state.set_flag(&"insulina_achada")
	assert_eq(QuestLog.current_step(quest, state), quest.step_texts[1], "depois, o segundo")
	state.set_flag(&"insulina_entregue")
	assert_eq(QuestLog.status(quest, state), QuestLog.Status.DONE, "o último passo termina")
	assert_eq(QuestLog.side_done(state), 1, "uma secundária concluída")
	assert_eq(QuestLog.status(null, state), QuestLog.Status.NOT_STARTED, "nula não começa")


func test_journal_lines_show_started_and_done() -> void:
	var state := StoryState.new()
	assert_eq(QuestLog.journal_lines(state).size(), 0, "nada começado, nada no Diário")
	state.set_flag(&"missao_mercado")
	state.set_flag(&"missao_escola")
	state.set_flag(&"escola_agua_entregue")
	var lines := QuestLog.journal_lines(state)
	assert_eq(lines.size(), 2, "as duas começadas")
	assert_eq(
		lines[0],
		"  História · Comida para o grupo: Entrar no supermercado da praça.",
		"a principal primeiro, com o passo atual"
	)
	assert_eq(lines[1], "  Secundária · Água para a escola (concluída)", "e a concluída")


func test_invalid_quests_report_their_problems() -> void:
	var quest := QuestData.new()
	quest.step_texts = PackedStringArray(["a", "b"])
	quest.step_flags = PackedStringArray(["x"])
	var problems := quest.validate()
	assert_true(problems.has("id vazio"), "sem id")
	assert_true(problems.has("start_flag vazio"), "sem marco de início")
	assert_true(problems.has("cada passo precisa de um texto e de um marco"), "passos tortos")
