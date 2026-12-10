extends TestCase
## UI01: o HUD precisa saber se há combate. Vale com um infectado perseguindo o grupo ou
## com um golpe dado ou levado nos últimos 4 s.


func test_starts_out_of_combat() -> void:
	var tracker := CombatTracker.new()
	assert_false(tracker.in_combat(), "começa fora de combate")
	assert_false(tracker.tick(TICK), "e continua assim sem nada acontecer")


func test_hunters_mean_combat() -> void:
	var tracker := CombatTracker.new()
	tracker.set_hunters(2)
	assert_true(tracker.tick(TICK), "com infectados perseguindo, há combate")
	tracker.set_hunters(0)
	assert_false(tracker.tick(TICK), "sem eles, acaba")
	tracker.set_hunters(-3)
	assert_false(tracker.in_combat(), "uma contagem negativa vale como zero")


func test_a_hit_keeps_combat_for_a_while() -> void:
	var tracker := CombatTracker.new()
	tracker.note_hit()
	assert_true(tracker.in_combat(), "um golpe começa o combate")
	for _tick: int in 230:
		tracker.tick(TICK)
	assert_true(tracker.in_combat(), "3,8 s depois ainda vale")
	for _tick: int in 15:
		tracker.tick(TICK)
	assert_false(tracker.in_combat(), "e acaba 4 s depois do último golpe")
