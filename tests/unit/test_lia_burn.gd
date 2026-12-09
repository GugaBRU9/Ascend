extends TestCase
## A queimadura das mãos da Lia (cena 4): uma ferida de verdade, aplicada uma vez só por
## história, que a pomada da farmácia trata.


func test_the_burn_is_real_and_happens_once() -> void:
	var state := StoryState.new()
	var lia := Survivor.new(&"lia", "Lia", HealthModel.new(80.0))
	assert_true(LiaBurn.apply(lia, state), "a maçaneta queima as mãos dela")
	assert_true(lia.injuries.has(Injury.Kind.BURN), "uma queimadura")
	assert_true(state.has_flag(LiaBurn.FLAG), "marcada na história")
	var treatments := Injury.treatments(Injury.Kind.BURN)
	assert_true(treatments[0].has("pomada_queimadura"), "a pomada trata")
	lia.injuries.remove(Injury.Kind.BURN)
	assert_false(LiaBurn.apply(lia, state), "tratada, não queima de novo")
	assert_false(lia.injuries.has(Injury.Kind.BURN), "e continua tratada")


func test_without_someone_nothing_burns() -> void:
	var state := StoryState.new()
	assert_false(LiaBurn.apply(null, state), "sem a Lia, nada")
	assert_false(state.has_flag(LiaBurn.FLAG), "e a marca não é gasta")
