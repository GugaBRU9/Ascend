extends TestCase
## RF14.3 e RF14.4: os diálogos são arquivos de dados, conferidos por inteiro antes de
## serem usados. Um arquivo com qualquer problema é recusado.

const VALID := """
{
	"id": "teste",
	"start": "a",
	"nodes": {
		"a": {
			"effects": {"set_flags": ["viu_a"], "clear_flags": ["antigo"], "trust": {"caio": -1}},
			"lines": [
				{"speaker": "Caio", "text": "Oi."},
				{
					"text": "Sem nome de quem fala.",
					"requires": {
						"flags": ["x"],
						"not_flags": ["y"],
						"trust_at_least": {"caio": "neutra"},
						"trust_at_most": {"lia": "alta"},
						"chose": [["outro", "sim"]]
					}
				}
			],
			"choices": [
				{"id": "sim", "text": "Sim.", "next": "b", "effects": {"trust": {"caio": 2}}},
				{"id": "nao", "text": "Não.", "requires": {"flags": ["x"]}}
			]
		},
		"b": {"lines": [{"speaker": "Lia", "text": "Certo."}]}
	}
}
"""


func test_reads_a_valid_dialogue() -> void:
	var problems := PackedStringArray()
	var dialogue := DialogueLoader.parse(VALID, problems)
	assert_eq(problems.size(), 0, "um arquivo certo não tem problemas")
	assert_true(dialogue != null, "e vira um diálogo")
	if dialogue == null:
		return
	assert_eq(dialogue.id, &"teste", "o nome do diálogo")
	assert_eq(dialogue.start, "a", "o trecho inicial")
	assert_eq(dialogue.nodes.size(), 2, "os dois trechos")
	var first := dialogue.node("a")
	assert_eq(first.lines.size(), 2, "as duas falas")
	assert_eq(first.lines[0].speaker, "Caio", "quem fala")
	assert_eq(first.lines[0].text, "Oi.", "o que fala")
	assert_true(first.lines[0].condition == null, "fala sem exigência vale sempre")
	assert_eq(first.lines[1].speaker, "", "o nome de quem fala é opcional")
	assert_eq(first.choices.size(), 2, "as duas opções")
	assert_eq(first.choices[0].id, &"sim", "o nome da opção")
	assert_eq(first.choices[0].next, "b", "para onde ela leva")
	assert_eq(first.choices[1].next, "", "opção sem destino termina o diálogo")
	assert_eq(dialogue.node("b").lines[0].speaker, "Lia", "o segundo trecho")


func test_reads_requirements_and_effects() -> void:
	var dialogue := DialogueLoader.parse(VALID)
	assert_true(dialogue != null, "o arquivo é lido")
	if dialogue == null:
		return
	var first := dialogue.node("a")
	var condition := first.lines[1].condition
	assert_true(condition.flags.size() == 1 and condition.flags[0] == &"x", "marcos exigidos")
	assert_true(
		condition.not_flags.size() == 1 and condition.not_flags[0] == &"y", "marcos proibidos"
	)
	assert_eq(condition.trust_at_least[&"caio"], StoryState.TrustLevel.NEUTRAL, "confiança mínima")
	assert_eq(condition.trust_at_most[&"lia"], StoryState.TrustLevel.HIGH, "confiança máxima")
	assert_eq(condition.chose.size(), 1, "uma escolha exigida")
	assert_eq(condition.chose[0], PackedStringArray(["outro", "sim"]), "o par diálogo e escolha")
	var effect := first.effect
	assert_true(
		effect.set_flags.size() == 1 and effect.set_flags[0] == &"viu_a", "marcos ligados ao entrar"
	)
	assert_true(
		effect.clear_flags.size() == 1 and effect.clear_flags[0] == &"antigo", "marcos desligados"
	)
	assert_eq(first.effect.trust[&"caio"], -1, "mudança de confiança do trecho")
	assert_eq(first.choices[0].effect.trust[&"caio"], 2, "mudança de confiança da opção")
	assert_true(first.choices[1].effect == null, "opção sem efeito")


# Todo arquivo da pasta, para um diálogo recusado aparecer aqui e não só na hora de jogar.
func test_game_files_are_valid() -> void:
	var names := PackedStringArray()
	for file_name: String in DirAccess.get_files_at(DialogueLoader.DIALOGUE_DIR):
		if file_name.ends_with(".json"):
			names.append(file_name.get_basename())
	assert_true(names.size() >= 15, "a pasta tem os diálogos do jogo (%d)" % names.size())
	for dialogue_name: String in names:
		var problems := PackedStringArray()
		var dialogue := DialogueLoader.load_named(dialogue_name, problems)
		assert_true(dialogue != null, "o arquivo %s é aceito: %s" % [dialogue_name, problems])
		if dialogue != null:
			assert_eq(String(dialogue.id), dialogue_name, "o nome dentro do arquivo é o do arquivo")


func test_file_names_cannot_leave_the_dialogue_folder() -> void:
	for bad_name: String in ["../project", "sub/pasta", "arquivo.json", "", "a:b"]:
		var problems := PackedStringArray()
		assert_true(
			DialogueLoader.load_named(bad_name, problems) == null, "'%s' é recusado" % bad_name
		)
		assert_eq(problems.size(), 1, "com o motivo")
	var missing := PackedStringArray()
	assert_true(DialogueLoader.load_named("nao_existe", missing) == null, "arquivo que não existe")
	assert_true(missing.size() == 1 and missing[0].contains("não encontrado"), "com o motivo")


func test_broken_json_is_rejected() -> void:
	_rejects("{isto não é json", "JSON inválido")
	_rejects("[1, 2]", "raiz")
	_rejects('"só um texto"', "raiz")


func test_unknown_fields_are_rejected() -> void:
	_rejects(
		_with_node('{"lines": [{"text": "Oi."}], "script": "rm -rf"}'),
		"campo desconhecido 'script'"
	)
	_rejects(_with_node('{"lines": [{"text": "Oi.", "cor": "azul"}]}'), "campo desconhecido 'cor'")
	_rejects(
		_with_node('{"lines": [{"text": "Oi.", "requires": {"nivel": 3}}]}'),
		"campo desconhecido 'nivel'"
	)
	_rejects(
		_with_node('{"lines": [{"text": "Oi."}], "effects": {"dar_item": "faca"}}'),
		"campo desconhecido 'dar_item'"
	)
	_rejects('{"id": "t", "start": "a", "nodes": {"a": {"next": ""}}, "extra": 1}', "'extra'")


func test_wrong_types_are_rejected() -> void:
	_rejects(_with_node('{"lines": [{"text": 5}]}'), "não é um texto")
	_rejects(_with_node('{"lines": "Oi."}'), "não é uma lista")
	_rejects(_with_node('{"lines": ["Oi."]}'), "fala que não é um objeto")
	_rejects(_with_node('"Oi."'), "não é um objeto")
	_rejects(_with_node('{"lines": [{"text": "   "}]}'), "está vazio")
	_rejects(_with_node('{"lines": [{"speaker": "Caio"}]}'), "falta 'text'")
	_rejects('{"id": "t", "start": "a", "nodes": []}', "'nodes'")
	_rejects('{"start": "a", "nodes": {"a": {"lines": [{"text": "Oi."}]}}}', "falta 'id'")


func test_structure_problems_are_rejected() -> void:
	_rejects('{"id": "t", "start": "z", "nodes": {"a": {"lines": [{"text": "Oi."}]}}}', "inicial")
	_rejects(_with_node('{"lines": [{"text": "Oi."}], "next": "sumiu"}'), "que não existe")
	_rejects(
		_with_node('{"choices": [{"id": "x", "text": "Ir.", "next": "sumiu"}]}'), "que não existe"
	)
	_rejects(_with_node("{}"), "está vazio")
	_rejects(_with_node('{"choices": [{"id": "x", "text": "Ir."}], "next": "a"}'), "ao mesmo tempo")
	var five := PackedStringArray()
	for index: int in 5:
		five.append('{"id": "o%d", "text": "Opção."}' % index)
	_rejects(_with_node('{"choices": [%s]}' % ", ".join(five)), "mais de 4 opções")
	_rejects(_with_node('{"lines": [{"text": "%s"}]}' % "a".repeat(401)), "passa de 400")


func test_endless_sequences_are_rejected() -> void:
	_rejects(
		(
			'{"id": "t", "start": "a", "nodes": {'
			+ '"a": {"lines": [{"text": "Um."}], "next": "b"},'
			+ '"b": {"lines": [{"text": "Dois."}], "next": "a"}}}'
		),
		"nunca termina"
	)
	_rejects(_with_node('{"lines": [{"text": "De novo."}], "next": "a"}'), "nunca termina")
	# Voltar a um trecho por uma escolha é permitido: o jogador decide quando sair.
	var hub := (
		'{"id": "t", "start": "a", "nodes": {"a": {"lines": [{"text": "E agora?"}], "choices": ['
		+ '{"id": "mais", "text": "Conta mais.", "next": "a"}, {"id": "sair", "text": "Tchau."}]}}}'
	)
	assert_true(DialogueLoader.parse(hub) != null, "um trecho que volta por escolha é aceito")


func test_bad_requirements_and_effects_are_rejected() -> void:
	_rejects(_with_requires('{"trust_at_least": {"caio": "enorme"}}'), "nível de confiança")
	_rejects(_with_requires('{"trust_at_most": {"caio": 2}}'), "nível de confiança")
	_rejects(_with_requires('{"chose": [["só_um"]]}'), "pares")
	_rejects(_with_requires('{"chose": ["texto"]}'), "pares")
	_rejects(_with_requires('{"flags": [3]}'), "nome inválido")
	_rejects(_with_requires('"sempre"'), "'requires' não é um objeto")
	_rejects(_with_effects('{"trust": {"caio": 1.5}}'), "confiança inválida")
	_rejects(_with_effects('{"trust": {"caio": 99}}'), "confiança inválida")
	_rejects(_with_effects('{"trust": {"caio": "muito"}}'), "confiança inválida")
	_rejects(_with_effects('{"set_flags": "marco"}'), "não é uma lista")
	_rejects(_with_effects("[]"), "'effects' não é um objeto")


func test_all_problems_are_listed_at_once() -> void:
	var problems := PackedStringArray()
	var text := _with_node('{"lines": [{"text": 5, "cor": "azul"}], "next": "sumiu"}')
	assert_true(DialogueLoader.parse(text, problems) == null, "o arquivo é recusado")
	assert_true(problems.size() >= 3, "com os três problemas de uma vez: %s" % [problems])


# Um diálogo com um só trecho, "a", com o conteúdo dado.
func _with_node(node_json: String) -> String:
	return '{"id": "t", "start": "a", "nodes": {"a": %s}}' % node_json


func _with_requires(requires_json: String) -> String:
	return _with_node('{"lines": [{"text": "Oi.", "requires": %s}]}' % requires_json)


func _with_effects(effects_json: String) -> String:
	return _with_node('{"lines": [{"text": "Oi."}], "effects": %s}' % effects_json)


func _rejects(text: String, expected_problem: String) -> void:
	var problems := PackedStringArray()
	var dialogue := DialogueLoader.parse(text, problems)
	assert_true(dialogue == null, "arquivo com '%s' é recusado" % expected_problem)
	var found := false
	for problem: String in problems:
		if problem.contains(expected_problem):
			found = true
	assert_true(found, "o problema '%s' é apontado em: %s" % [expected_problem, problems])
