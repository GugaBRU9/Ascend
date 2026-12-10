extends TestCase
## RF14.3, RF14.4 e CP05: o diálogo mostra uma fala de cada vez, oferece só as opções que
## valem, registra a escolha e aplica o que ela muda.

const BRANCHING := """
{
	"id": "conversa",
	"start": "a",
	"nodes": {
		"a": {
			"effects": {"set_flags": ["conversou"]},
			"lines": [
				{"speaker": "Caio", "text": "Primeira."},
				{
					"speaker": "Caio",
					"text": "Só com confiança alta.",
					"requires": {"trust_at_least": {"caio": "alta"}}
				},
				{"speaker": "Lia", "text": "Segunda."}
			],
			"choices": [
				{
					"id": "ajudar",
					"text": "Eu ajudo.",
					"next": "b",
					"effects": {"trust": {"caio": 2}, "set_flags": ["ajudou"]}
				},
				{"id": "recusar", "text": "Não dá.", "effects": {"trust": {"caio": -2}}},
				{
					"id": "segredo",
					"text": "Sobre aquele dia...",
					"next": "b",
					"requires": {"flags": ["sabe_do_segredo"]}
				}
			]
		},
		"b": {"lines": [{"speaker": "Caio", "text": "Valeu."}], "next": "c"},
		"c": {"effects": {"set_flags": ["passou_por_c"]}, "next": "d"},
		"d": {"lines": [{"speaker": "Lia", "text": "Vamos."}]}
	}
}
"""

var _runner: DialogueRunner
var _state: StoryState
var _shown: PackedStringArray
var _offered: Array[int]
var _finished: Array[int]


func before_each() -> void:
	_runner = DialogueRunner.new()
	_state = StoryState.new()
	_shown = PackedStringArray()
	_offered = []
	_finished = [0]
	_runner.line_shown.connect(_on_line_shown)
	_runner.choices_shown.connect(_on_choices_shown)
	_runner.finished.connect(_on_finished)


func test_shows_one_line_at_a_time() -> void:
	assert_true(_runner.start(_branching(), _state), "o diálogo começa")
	assert_true(_runner.is_active(), "está em curso")
	assert_eq(_runner.script_id(), &"conversa", "com o nome do arquivo")
	assert_eq(_shown.size(), 1, "só a primeira fala aparece")
	assert_eq(_shown[0], "Primeira.", "na ordem do arquivo")
	_runner.advance()
	assert_eq(_shown[1], "Segunda.", "a fala com exigência não atendida é pulada")
	assert_false(_runner.is_choosing(), "ainda não é hora de escolher")
	_runner.advance()
	assert_true(_runner.is_choosing(), "no fim do trecho, vêm as opções")
	assert_eq(_shown.size(), 2, "sem fala nova")


func test_conditional_lines_follow_the_story() -> void:
	_state.add_trust(&"caio", 2)
	_runner.start(_branching(), _state)
	_runner.advance()
	assert_eq(
		_shown[1], "Só com confiança alta.", "com confiança alta, a fala extra aparece (CP05)"
	)
	_runner.advance()
	assert_eq(_shown[2], "Segunda.", "e depois a seguinte")


func test_offers_only_the_choices_that_apply() -> void:
	_reach_choices()
	assert_true(
		_offered.size() == 1 and _offered[0] == 2, "sem o marco, a terceira opção não é oferecida"
	)
	assert_eq(_runner.choices()[1].id, &"recusar", "as outras ficam na ordem do arquivo")
	_runner = DialogueRunner.new()
	_state.set_flag(&"sabe_do_segredo")
	_runner.start(_branching(), _state)
	_runner.advance()
	_runner.advance()
	assert_eq(_runner.choices().size(), 3, "com o marco, as três são oferecidas")


func test_waits_for_the_choice() -> void:
	_reach_choices()
	_runner.advance()
	assert_true(_runner.is_choosing(), "avançar não pula a escolha")
	assert_false(_runner.choose(-1), "número negativo não vale")
	assert_false(_runner.choose(2), "nem um número além das opções oferecidas")
	assert_eq(_state.choice_count(), 0, "e nada é registrado")


func test_choice_is_recorded_and_changes_the_story() -> void:
	_reach_choices()
	assert_true(_runner.choose(0), "a escolha é aceita")
	assert_true(_state.chose(&"conversa", &"ajudar"), "fica registrada (RF14.4)")
	assert_eq(_state.trust_of(&"caio"), 2, "muda a confiança (CP05)")
	assert_true(_state.has_flag(&"ajudou"), "e liga o marco dela")
	assert_false(_runner.is_choosing(), "a escolha acabou")
	assert_eq(_shown[_shown.size() - 1], "Valeu.", "o diálogo segue pelo trecho da opção")


func test_passes_through_silent_nodes_and_finishes() -> void:
	_reach_choices()
	_runner.choose(0)
	_runner.advance()
	assert_true(_state.has_flag(&"passou_por_c"), "um trecho sem falas aplica o efeito e segue")
	assert_eq(_shown[_shown.size() - 1], "Vamos.", "até a fala seguinte")
	assert_eq(_finished[0], 0, "ainda não terminou")
	_runner.advance()
	assert_eq(_finished[0], 1, "depois da última fala, termina")
	assert_false(_runner.is_active(), "e não está mais em curso")
	_runner.advance()
	assert_eq(_finished[0], 1, "avançar um diálogo terminado não faz nada")


func test_choice_without_destination_ends_the_dialogue() -> void:
	_reach_choices()
	assert_true(_runner.choose(1), "a escolha é aceita")
	assert_eq(_state.trust_of(&"caio"), -2, "o efeito é aplicado")
	assert_eq(_finished[0], 1, "e o diálogo termina")


func test_node_effects_apply_on_entering() -> void:
	_runner.start(_branching(), _state)
	assert_true(_state.has_flag(&"conversou"), "o marco do trecho é ligado ao entrar nele")


func test_does_not_start_without_a_valid_dialogue() -> void:
	assert_false(_runner.start(null, _state), "sem diálogo")
	assert_false(_runner.start(_branching(), null), "sem história")
	var broken := DialogueScript.new()
	broken.start = "nao_existe"
	assert_false(_runner.start(broken, _state), "com um começo que não existe")
	assert_eq(_finished[0], 0, "nada começa, nada termina")


func test_a_loop_of_silent_nodes_does_not_hang() -> void:
	# O leitor de arquivos recusa um laço assim; aqui o diálogo é montado à mão para
	# conferir que o condutor também não trava.
	var loop := DialogueScript.new()
	loop.id = &"laco"
	loop.start = "a"
	for pair: Array in [["a", "b"], ["b", "a"]]:
		var node := DialogueNode.new()
		node.id = pair[0]
		node.next = pair[1]
		loop.nodes[node.id] = node
	assert_false(_runner.start(loop, _state), "um laço sem falas termina sozinho")
	assert_eq(_finished[0], 1, "e avisa que terminou")


func test_trust_decides_what_caio_says_in_the_test_room() -> void:
	var dialogue := DialogueLoader.load_named("sala_caio")
	assert_true(dialogue != null, "o diálogo da sala é lido")
	if dialogue == null:
		return
	_runner.start(dialogue, _state)
	assert_true(_shown[0].begins_with("Essa sala"), "na primeira conversa, a apresentação")
	_runner.advance()
	_runner.advance()
	assert_eq(_runner.choices().size(), 3, "com confiança neutra, três opções")
	_runner.choose(0)
	assert_eq(_state.trust_of(&"caio"), 1, "o plano do alarme agrada o Caio")
	_runner.advance()
	assert_false(_runner.is_active(), "depois da resposta, a conversa termina")
	_state.add_trust(&"caio", 1)
	_shown.clear()
	_runner.start(dialogue, _state)
	assert_true(_shown[0].begins_with("Fala."), "com confiança alta, ele recebe bem")
	_runner.advance()
	_runner.advance()
	assert_eq(_runner.choices().size(), 4, "e uma opção a mais aparece (CP05)")
	_runner.choose(3)
	assert_false(_runner.is_active(), "a opção de deixar para depois encerra a conversa")
	_state.add_trust(&"caio", -5)
	_shown.clear()
	_runner.start(dialogue, _state)
	assert_true(_shown[0].begins_with("Tá."), "com confiança baixa, ele responde seco")


func test_lia_remembers_what_happened() -> void:
	var dialogue := DialogueLoader.load_named("sala_lia")
	assert_true(dialogue != null, "o diálogo da sala é lido")
	if dialogue == null:
		return
	_runner.start(dialogue, _state)
	assert_true(_shown[0].begins_with("Se eu cair"), "antes de cair, ela pede ajuda")
	_runner.advance()
	assert_false(_runner.is_active(), "é uma fala só")
	_state.set_flag(&"lia_ja_caiu")
	_state.record_choice(&"sala_caio", &"de_frente")
	_shown.clear()
	_runner.start(dialogue, _state)
	assert_true(_shown[0].begins_with("Tu voltou"), "depois de levantada, ela agradece")
	_runner.advance()
	assert_true(_shown[1].begins_with("O Caio"), "e comenta a escolha feita com o Caio (RF14.4)")


func _branching() -> DialogueScript:
	return DialogueLoader.parse(BRANCHING)


# Leva o diálogo de teste até a escolha do primeiro trecho.
func _reach_choices() -> void:
	_runner.start(_branching(), _state)
	_runner.advance()
	_runner.advance()


# Ligado a um método, e não a uma lambda: a lambda prenderia este teste no objeto que ele
# guarda (um ciclo de referências que só some quando o jogo fecha).
func _on_line_shown(line: DialogueLine) -> void:
	_shown.append(line.text)


func _on_choices_shown(choices: Array[DialogueChoice]) -> void:
	_offered.append(choices.size())


func _on_finished() -> void:
	_finished[0] += 1
