extends TestCase
## Antes da mancha despertar (terraço, cena 11), o protagonista é uma pessoa comum: sem
## experiência, nível, fragmentos nem aba Evolução. Fora do prólogo ela já despertou.


func test_prologue_places_start_asleep() -> void:
	var state := StoryState.new()
	for place: StringName in [&"apartamento", &"instituto_queda", &"avenida", &"terraco"]:
		assert_true(Places.is_prologue(place), "%s é do prólogo" % place)
		assert_false(Awakening.is_awake(place, state), "em %s a mancha ainda dorme" % place)


func test_after_the_prologue_it_is_awake() -> void:
	var state := StoryState.new()
	assert_false(Places.is_prologue(&"bairro"), "o bairro já é depois do prólogo")
	assert_true(Awakening.is_awake(&"bairro", state), "no bairro ela já despertou")
	assert_true(Awakening.is_awake(Places.TEST_ROOM, state), "e na sala de testes também")
	assert_true(Awakening.is_awake(&"", state), "um nível sem lugar não trava nada")


func test_the_flag_wakes_it_inside_the_prologue() -> void:
	var state := StoryState.new()
	state.set_flag(Awakening.FLAG)
	assert_true(Awakening.is_awake(&"terraco", state), "depois do braço, no terraço")
