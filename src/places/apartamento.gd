extends GameLevel
## Cena 1 do prólogo: o apartamento, na manhã do dia 0. Ensina o crafting.
##
## O protagonista acorda no quarto, com a tela no escuro e o letreiro da data. O objetivo é
## tomar café da manhã: pegar os ingredientes na geladeira e no armário, combinar no fogão
## ou no balcão, comer e tentar fazer o café (o pote está vazio). Com as duas coisas feitas,
## em qualquer ordem, a porta de saída libera e o objetivo vira ir para a faculdade.

const OPENING_TITLE: String = "Dia 0, quarta-feira, 6h40"
const OPENING_SUBTITLE: String = (
	"Lá fora, o barulho de sempre: um ônibus freando, um cachorro latindo, alguém varrendo"
	+ " a calçada."
)
const OPENING_SECONDS: float = 3.2
const OPENING_FADE: float = 1.0
const BREAKFAST: StringName = &"cafe_da_manha"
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
		Story.set_objective(Objective.new(BREAKFAST, "Tome café da manhã."))


func _start() -> void:
	Story.state.changed.connect(_check_breakfast)
	_check_breakfast()
	if not from_save:
		_play_opening()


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


# Comer e tentar o café, em qualquer ordem, terminam a cena. Chamado a cada mudança da
# história; o marco de fim faz a segunda chamada (a do próprio marco) parar logo.
func _check_breakfast() -> void:
	var state := Story.state
	if state.has_flag(DONE_FLAG):
		return
	if not (state.has_flag(ATE_FLAG) and state.has_flag(COFFEE_FLAG)):
		return
	state.set_flag(DONE_FLAG)
	var door := piece("PortaDeSaida") as Node2D
	var target := door.global_position / GameConfig.PX_PER_M
	Story.set_objective(Objective.new(GO_TO_SCHOOL, "Vá para a faculdade.").at(target))
	Story.reach_milestone(DONE_MILESTONE)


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
