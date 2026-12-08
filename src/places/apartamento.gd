extends GameLevel
## Cena 1 do prólogo: o apartamento, na manhã do dia 0. Ensina o crafting.
##
## O protagonista acorda no quarto, com a tela no escuro e o letreiro da data. O objetivo é
## tomar café da manhã: pegar os ingredientes na geladeira e no armário, combinar no fogão
## ou no balcão, comer e tentar fazer o café (o pote está vazio). Com as duas coisas feitas,
## em qualquer ordem, a porta de saída libera e o objetivo vira ir para a faculdade.
##
## É o tutorial, então o objetivo guia passo a passo (`Step`): cada passo tem o seu texto
## e a seta até onde fazer, e a porta trancada diz o que falta.

## Os passos do café da manhã, na ordem em que o objetivo os pede.
enum Step { GET_FOOD, COOK, EAT, COFFEE, DONE }

const OPENING_TITLE: String = "Dia 0, quarta-feira, 6h40"
const OPENING_SUBTITLE: String = (
	"Lá fora, o barulho de sempre: um ônibus freando, um cachorro latindo, alguém varrendo"
	+ " a calçada."
)
const OPENING_SECONDS: float = 3.2
const OPENING_FADE: float = 1.0
const BREAKFAST: StringName = &"cafe_da_manha"
## Cada passo: o id do objetivo (ids diferentes fazem o HUD mostrar a troca), o texto, a
## peça para onde a seta aponta e o que o protagonista diz na porta trancada.
const STEPS: Dictionary = {
	Step.GET_FOOD:
	[
		BREAKFAST,
		"Tome café da manhã: pegue comida na geladeira e no armário.",
		"Geladeira",
		"Não vou sair de barriga vazia.",
	],
	Step.COOK:
	[
		&"cafe_cozinhar",
		"Cozinhe no fogão (ovo, pão...) e coma o prato pela mochila.",
		"Fogao",
		"Não vou sair de barriga vazia.",
	],
	Step.EAT:
	[
		&"cafe_comer",
		"Coma o prato: abra a mochila, escolha o prato e use Comer.",
		"",
		"Não vou sair de barriga vazia.",
	],
	Step.COFFEE:
	[
		&"cafe_fazer_cafe",
		"Falta o café: leve o pote de café ao fogão e combine.",
		"Fogao",
		"Sem café eu não funciono. Cadê o pote?",
	],
}
## O que vem da geladeira e do armário para cozinhar.
const INGREDIENTS: Array[StringName] = [&"ovo", &"leite", &"manteiga", &"pao"]
const GO_TO_SCHOOL: StringName = &"ir_para_faculdade"
## O marco de quem comeu (posto ao comer) e o de quem tentou o café (posto pela receita).
const ATE_FLAG: StringName = ItemActions.ATE_FLAG
const COFFEE_FLAG: StringName = &"tentou_cafe"
## O marco que libera a porta de saída.
const DONE_FLAG: StringName = &"cafe_tomado"
const DONE_MILESTONE: StringName = &"marco_cafe_tomado"
const SHOWER_FADE: float = 0.4
const SHOWER_DARK: float = 0.8
const TV_TEXT: String = (
	"...há 66 milhões de anos, um asteroide de cerca de dez quilômetros atingiu o que hoje"
	+ " é o México, e em pouco tempo três quartos das espécies do planeta desapareceram..."
)
const TV_SECONDS: float = 6.0
const TV_REPLY_DELAY: float = 3.5
const TV_REPLY: String = "Ainda bem que isso foi há 66 milhões de anos."


func _setup() -> void:
	(piece("Chuveiro") as Interactable).interacted.connect(_on_shower)
	(piece("TV") as Interactable).interacted.connect(_on_tv)
	# Antes do save do começo, para ele já guardar o objetivo.
	if not from_save:
		Story.set_objective(Objective.new(BREAKFAST, STEPS[Step.GET_FOOD][1] as String))


func _start() -> void:
	Story.state.changed.connect(_check_breakfast)
	player.survivor.backpack.changed.connect(_check_breakfast)
	_check_breakfast()
	if not from_save:
		_play_opening()


## O passo do café da manhã para quem `ate` (comeu), tentou o `coffee`, tem ingredientes
## (`has_ingredients`) e tem um prato pronto (`has_dish`). Comer e o café valem em
## qualquer ordem. O(1).
static func breakfast_step(ate: bool, coffee: bool, has_ingredients: bool, has_dish: bool) -> Step:
	if ate and coffee:
		return Step.DONE
	if ate:
		return Step.COFFEE
	if has_dish:
		return Step.EAT
	if has_ingredients:
		return Step.COOK
	return Step.GET_FOOD


## Diz se o café da manhã da cena já terminou (comeu e tentou o café).
func breakfast_done() -> bool:
	return Story.state.has_flag(DONE_FLAG)


func _play_opening() -> void:
	cutscene.set_control(false)
	cutscene.cover()
	cutscene.show_title(OPENING_TITLE, OPENING_SUBTITLE)
	await cutscene.wait(OPENING_SECONDS)
	cutscene.clear_title()
	await cutscene.fade_in(OPENING_FADE)
	cutscene.set_control(true)
	Notices.post(
		InputPrompts.hint(
			InputScheme.CHARACTER,
			"segure: objetivo e seta · toque: mochila",
			InputDevice.is_gamepad()
		)
	)


# Comer e tentar o café, em qualquer ordem, terminam a cena. Chamado a cada mudança da
# história; o marco de fim faz a segunda chamada (a do próprio marco) parar logo.
func _check_breakfast() -> void:
	var state := Story.state
	if state.has_flag(DONE_FLAG):
		return
	var step := breakfast_step(
		state.has_flag(ATE_FLAG), state.has_flag(COFFEE_FLAG), _has_ingredients(), _has_dish()
	)
	if step != Step.DONE:
		_guide(step)
		return
	state.set_flag(DONE_FLAG)
	var door := piece("PortaDeSaida") as Node2D
	var target := door.global_position / GameConfig.PX_PER_M
	Story.set_objective(Objective.new(GO_TO_SCHOOL, "Vá para a faculdade.").at(target))
	Story.reach_milestone(DONE_MILESTONE)


# Põe o objetivo do passo, com a seta, e o comentário da porta trancada.
func _guide(step: Step) -> void:
	var info: Array = STEPS[step]
	var objective := Objective.new(info[0] as StringName, info[1] as String)
	var target := info[2] as String
	if not target.is_empty():
		objective.at((piece(target) as Node2D).global_position / GameConfig.PX_PER_M)
	Story.set_objective(objective)
	(piece("PortaDeSaida") as Exit).locked_comment = info[3] as String


func _has_ingredients() -> bool:
	var backpack := player.survivor.backpack
	for item_id: StringName in INGREDIENTS:
		if backpack.count_of(item_id) > 0:
			return true
	return false


func _has_dish() -> bool:
	var backpack := player.survivor.backpack
	for slot: int in Backpack.SLOTS:
		var stack := backpack.stack_at(slot)
		if stack != null and stack.item.edible:
			return true
	return false


# A tela escurece por um instante e volta.
func _on_shower(by: Player) -> void:
	if not cutscene.has_control():
		return
	cutscene.set_control(false)
	await cutscene.fade_out(SHOWER_FADE)
	await cutscene.wait(SHOWER_DARK)
	await cutscene.fade_in(SHOWER_FADE)
	cutscene.set_control(true)
	SpeechBubble.say_on(by, "Agora sim.")


# O documentário fala primeiro; o protagonista responde depois.
func _on_tv(by: Player) -> void:
	SpeechBubble.say_on(piece("TV") as Node2D, TV_TEXT, TV_SECONDS)
	await cutscene.wait(TV_REPLY_DELAY)
	if is_instance_valid(by):
		SpeechBubble.say_on(by, TV_REPLY)
