extends TestCase
## RF10.1, RF11 e RF11.2: a partida entre cenas. O save pendente é entregue uma vez; gravar
## carimba data, tempo e modo; o permadeath apaga o save.


func before_each() -> void:
	TestSaves.clear()
	Session.reset()
	Session.store = TestSaves.store()


func test_new_game_and_writing() -> void:
	assert_false(Session.has_slot(), "sem partida, sem espaço")
	assert_false(Session.write(SaveGame.new()).is_empty(), "e sem espaço não grava")
	assert_false(Session.start_new(3, false), "só existem 3 espaços")
	assert_true(Session.start_new(1, true), "começa no espaço 2, em permadeath")
	Session.playtime = 42.0
	var saved: Array[int] = []
	Session.saved.connect(func(slot: int) -> void: saved.append(slot))
	assert_eq(Session.write(SaveGame.new()), "", "grava")
	assert_eq(saved.size(), 1, "e avisa")
	assert_eq(saved[0], 1, "o espaço gravado")
	var game := Session.store.read(1, PackedStringArray())
	assert_true(game.saved_at > 0, "com a data")
	assert_almost(game.playtime, 42.0, "o tempo de jogo", 0.001)
	assert_true(game.permadeath, "e o modo")
	Session.reset()


func test_loading_hands_the_save_over_once() -> void:
	var game := SaveGame.new()
	game.playtime = 90.0
	game.permadeath = true
	Session.store.write(2, game)
	var problems := PackedStringArray()
	assert_false(Session.load_slot(0, problems), "espaço vazio não carrega")
	assert_true(Session.continue_latest(problems), "Continuar acha o espaço 3")
	assert_eq(Session.slot, 2, "e passa a usar ele")
	assert_true(Session.permadeath, "com o modo do save")
	assert_almost(Session.playtime, 90.0, "e o tempo dele", 0.001)
	assert_true(Session.take_pending() != null, "a cena do jogo recebe o save")
	assert_eq(Session.take_pending(), null, "uma vez só")
	Session.end_permadeath_run()
	assert_false(Session.store.has(2), "o permadeath apaga o save")
	assert_false(Session.has_slot(), "e encerra a partida")


func test_milestones_are_announced_once() -> void:
	Story.reset()
	var reached: Array[StringName] = []
	var listener := func(milestone: StringName) -> void: reached.append(milestone)
	Story.milestone_reached.connect(listener)
	assert_true(Story.reach_milestone(&"marco_um"), "o primeiro marco avisa")
	assert_false(Story.reach_milestone(&"marco_um"), "o mesmo, de novo, não")
	assert_true(Story.state.has_flag(&"marco_um"), "e fica na história")
	assert_eq(reached.size(), 1, "um aviso só (RF11.2)")
	Story.milestone_reached.disconnect(listener)
	Story.reset()
