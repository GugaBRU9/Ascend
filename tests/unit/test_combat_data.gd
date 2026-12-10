extends TestCase
## Arquivos de dados do combate: a arma e os dois tipos de infectado da etapa 2.

const CROWBAR_PATH: String = "res://data/weapons/pe_de_cabra.tres"
const COMMON_PATH: String = "res://data/enemies/infectado_comum.tres"
const DOG_PATH: String = "res://data/enemies/cao_infectado.tres"


func test_crowbar_file_is_a_valid_weapon() -> void:
	var weapon := load(CROWBAR_PATH) as WeaponData
	assert_true(weapon != null, "o arquivo do pé de cabra é uma arma")
	if weapon == null:
		return
	assert_true(weapon.validate().is_empty(), "os valores do pé de cabra não têm problemas")
	assert_true(weapon.is_tool, "o pé de cabra também é ferramenta (CB03)")
	assert_eq(weapon.combo_length(), 3, "o combo tem 3 golpes (CB01)")


func test_infected_files_are_valid() -> void:
	for path: String in [COMMON_PATH, DOG_PATH]:
		var data := load(path) as InfectedData
		assert_true(data != null, "%s é um tipo de infectado" % path.get_file())
		if data == null:
			continue
		assert_true(data.validate().is_empty(), "%s não tem problemas" % path.get_file())


func test_the_two_types_play_differently() -> void:
	var common := load(COMMON_PATH) as InfectedData
	var dog := load(DOG_PATH) as InfectedData
	if common == null or dog == null:
		assert_true(false, "os dois arquivos de infectado carregam")
		return
	var run_speed := MovementTuning.new().run_speed
	assert_true(common.chase_speed < run_speed, "dá para fugir do infectado comum correndo")
	assert_true(dog.chase_speed > run_speed, "o cão é mais rápido que o protagonista")
	assert_true(dog.max_health < common.max_health, "o cão aguenta menos")
	assert_true(dog.lunge_distance > common.lunge_distance, "o cão dá um bote longo")
	assert_true(dog.silhouette != common.silhouette, "as formas são diferentes (RV03)")


func test_combat_is_short_and_heavy() -> void:
	var weapon := load(CROWBAR_PATH) as WeaponData
	var common := load(COMMON_PATH) as InfectedData
	if weapon == null or common == null:
		assert_true(false, "os arquivos de dados carregam")
		return
	var combo_total := 0.0
	for damage: float in weapon.combo_damage:
		combo_total += damage
	assert_true(combo_total >= common.max_health, "um combo completo derruba o infectado comum")
	var hits_to_die := ceilf(CombatTuning.new().max_health / common.attack_damage)
	assert_true(hits_to_die <= 5.0, "poucos golpes derrubam o jogador")


func test_invalid_values_are_reported() -> void:
	var data := InfectedData.new()
	data.max_health = 0.0
	data.attack_arc_degrees = 400.0
	assert_eq(data.validate().size(), 2, "vida zerada e arco acima de 360 são apontados")
	var tuning := CombatTuning.new()
	assert_true(tuning.validate().is_empty(), "os valores padrão do combate não têm problemas")
	tuning.hit_stop_frames = 30
	assert_false(tuning.validate().is_empty(), "pausa de impacto longa demais é apontada")
