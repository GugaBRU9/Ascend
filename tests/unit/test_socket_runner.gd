extends TestCase
## CR01 a CR05: encaixar e tirar fragmentos usando as mochilas do grupo, e o catálogo de
## descobertas do engaste. Também de onde vêm os fragmentos (infectados e desmontar).

var _you: Survivor
var _caio: Survivor
var _state: StoryState
var _core: FragmentCore


func before_each() -> void:
	_you = Survivor.new(&"protagonista", "Você", HealthModel.new(100.0))
	_caio = Survivor.new(&"caio", "Caio", HealthModel.new(90.0))
	_state = StoryState.new()
	_core = FragmentCore.new()


func test_inserting_takes_from_the_group_and_records_discoveries() -> void:
	var fire := Fragment.new(EvolutionType.Kind.FIRE, Fragment.Trigger.ON_HIT, 1)
	var air := Fragment.new(EvolutionType.Kind.AIR, Fragment.Trigger.PASSIVE, 1)
	_you.backpack.add(fire.item())
	_caio.backpack.add(air.item(), 2)
	assert_eq(SocketRunner.available(_group()).size(), 2, "os fragmentos do grupo, sem repetir")
	assert_eq(SocketRunner.insert(_core, 0, fire, _group(), _state), "", "encaixa")
	assert_eq(_you.backpack.count_of(fire.item_id()), 0, "e o fragmento sai da mochila")
	var found := PackedStringArray()
	SocketRunner.insert(_core, 1, air, _group(), _state, found)
	assert_eq(_caio.backpack.count_of(air.item_id()), 1, "da mochila de quem tem")
	assert_eq(found, PackedStringArray(["Chamas que se espalham"]), "a combinação é descoberta")
	assert_true(
		_state.discoveries().has("Engaste: Fogo + Ar → Chamas que se espalham"),
		"e vai para o catálogo (CR05)"
	)
	var again := PackedStringArray()
	_core.remove(1)
	SocketRunner.insert(_core, 1, air, _group(), _state, again)
	assert_eq(again.size(), 0, "descoberta só uma vez")
	assert_eq(
		SocketRunner.insert(_core, 2, air, _group(), _state), SocketRunner.NO_FRAGMENT, "acabou"
	)


func test_resonance_is_a_discovery() -> void:
	var found := PackedStringArray()
	for slot: int in 3:
		var fragment := Fragment.new(EvolutionType.Kind.EARTH, Fragment.Trigger.PASSIVE, 1)
		_you.backpack.add(fragment.item())
		SocketRunner.insert(_core, slot, fragment, _group(), _state, found)
	assert_eq(found, PackedStringArray(["Ressonância de Terra"]), "a ressonância é descoberta")


func test_removing_gives_back_a_weaker_fragment() -> void:
	var strong := Fragment.new(EvolutionType.Kind.WATER, Fragment.Trigger.ON_HURT, 2)
	_core.insert(0, strong)
	assert_eq(SocketRunner.removal_preview(_core, 0), "volta como Água I (dano)", "o aviso")
	assert_eq(SocketRunner.remove(_core, 0, _group()), "Água I (dano) voltou para a mochila.", "")
	assert_eq(_you.backpack.count_of(&"frag_agua_dano_1"), 1, "mais fraco (CR04)")
	_core.insert(0, Fragment.new(EvolutionType.Kind.WATER, Fragment.Trigger.ON_HURT, 1))
	assert_eq(SocketRunner.removal_preview(_core, 0), "se desfaz", "o de poder 1 avisa")
	assert_eq(SocketRunner.remove(_core, 0, _group()), "Água I (dano) se desfez.", "e some")


func test_removing_needs_space() -> void:
	_core.insert(0, Fragment.new(EvolutionType.Kind.MIND, Fragment.Trigger.PASSIVE, 3))
	for slot: int in Backpack.SLOTS:
		_you.backpack.add(ItemCatalog.find(&"frigideira"))
		_caio.backpack.add(ItemCatalog.find(&"frigideira"))
	assert_eq(SocketRunner.remove(_core, 0, _group()), SocketRunner.NO_SPACE, "sem espaço")
	assert_true(_core.fragment_at(0) != null, "o fragmento fica no núcleo")


func test_infected_drop_their_types() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var common := load("res://data/enemies/infectado_comum.tres") as InfectedData
	var data := common.duplicate() as InfectedData
	data.fragment_chance = 1.0
	for _try: int in 30:
		var fragment := FragmentDrop.from_infected(data, rng)
		assert_true(
			fragment.type in [EvolutionType.Kind.STRENGTH, EvolutionType.Kind.VIGOR],
			"o comum deixa Força ou Vigor"
		)
	data.fragment_chance = 0.0
	assert_true(FragmentDrop.from_infected(data, rng) == null, "sem chance, nada")
	var dog := load("res://data/enemies/cao_infectado.tres") as InfectedData
	assert_eq(dog.validate().size(), 0, "o cão é válido")
	assert_true(dog.fragment_types.has("ar"), "e deixa fragmentos de Ar")


func test_dismantling_gives_a_weak_fragment() -> void:
	var rng := RandomNumberGenerator.new()
	var fragment := FragmentDrop.from_dismantle(ItemCatalog.find(&"isqueiro"), rng)
	assert_eq(fragment.type, EvolutionType.Kind.FIRE, "o isqueiro vira Fogo")
	assert_eq(fragment.power, 1, "de poder 1")
	assert_true(FragmentDrop.from_dismantle(ItemCatalog.find(&"ovo"), rng) == null, "ovo não")


func _group() -> Array[Survivor]:
	return [_you, _caio]
