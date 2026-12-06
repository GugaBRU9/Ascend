extends TestCase
## Os dados dos companheiros (CP01): os arquivos do jogo são válidos e valores impossíveis
## são apontados.

const CAIO_PATH: String = "res://data/companions/caio.tres"
const LIA_PATH: String = "res://data/companions/lia.tres"


func test_defaults_are_valid() -> void:
	assert_eq(CompanionData.new().validate().size(), 0, "os valores padrão são válidos")


func test_game_files_are_valid_and_distinct() -> void:
	var caio := load(CAIO_PATH) as CompanionData
	var lia := load(LIA_PATH) as CompanionData
	assert_true(caio != null and lia != null, "os dois arquivos existem")
	if caio == null or lia == null:
		return
	assert_eq(caio.validate().size(), 0, "os dados do Caio são válidos")
	assert_eq(lia.validate().size(), 0, "os dados da Lia são válidos")
	assert_eq(caio.id, &"caio", "o nome do Caio nos dados da história")
	assert_eq(lia.id, &"lia", "o nome da Lia nos dados da história")
	assert_true(caio.silhouette != lia.silhouette, "cada um tem a sua forma (RV03)")
	assert_true(
		(
			caio.follow_distance > Companion.TALK_REACH_M
			and lia.follow_distance > Companion.TALK_REACH_M
		),
		"eles param fora do alcance de falar, para o aviso não aparecer sozinho"
	)


func test_impossible_values_are_reported() -> void:
	var data := CompanionData.new()
	data.id = &""
	data.max_health = 0.0
	data.revive_health_ratio = 1.5
	data.follow_slack = -1.0
	data.attack_arc_degrees = 400.0
	var problems := data.validate()
	assert_eq(problems.size(), 5, "cada valor impossível vira um problema")
	assert_true(_mentions(problems, "id"), "o nome vazio é apontado")
	assert_true(_mentions(problems, "max_health"), "a vida zero é apontada")
	assert_true(_mentions(problems, "revive_health_ratio"), "a fração de vida fora de 0 a 1")
	assert_true(_mentions(problems, "follow_slack"), "a folga negativa")
	assert_true(_mentions(problems, "360"), "o arco maior que a volta inteira")


func _mentions(problems: PackedStringArray, word: String) -> bool:
	for problem: String in problems:
		if problem.contains(word):
			return true
	return false
