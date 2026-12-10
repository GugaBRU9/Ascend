extends GameLevel
## Cena 1 do prólogo: o apartamento, na manhã do dia 0. Ensina a andar, a interagir e a ler
## o objetivo, uma coisa de cada vez.
##
## A tela abre no escuro, com a data (um dia e meio antes da abertura a frio). No primeiro
## segundo com controle, a dica de andar. O celular do lado da cama tem uma mensagem do
## Caio (o objetivo aponta para ele), lembrando da prova das 10h e dizendo que leva o café
## (o pote de casa está vazio). Na sala, a TV fala sozinha do asteroide, numa conversa. O
## café da manhã é o pão da mesa, numa interação só; a porta de saída fica trancada até ele
## comer e diz o que falta.
##
## A cozinha (geladeira, armário, fogão e balcão) não ensina nada de manhã: "sem tempo pra
## cozinhar". Ela ensina o armazém e o crafting à tarde, quando há necessidade de verdade.

## Os passos da manhã, na ordem em que o objetivo os pede.
enum Step { PHONE, EAT, DONE }

const OPENING_TITLE: String = "Dia 0, quarta-feira, 6h40"
const OPENING_SUBTITLE: String = (
	"Um dia e meio antes.\nLá fora, o barulho de sempre: um ônibus freando, um cachorro"
	+ " latindo, alguém varrendo a calçada."
)
const OPENING_SECONDS: float = 3.6
const OPENING_FADE: float = 1.0
const READ_PHONE: StringName = &"ler_o_celular"
const BREAKFAST: StringName = &"cafe_da_manha"
const GO_TO_SCHOOL: StringName = &"ir_para_faculdade"
## Cada passo: o id do objetivo, o texto e a peça para onde a seta aponta.
const STEPS: Dictionary = {
	Step.PHONE: [READ_PHONE, "Leia o celular, do lado da cama.", "Celular"],
	Step.EAT: [BREAKFAST, "Coma alguma coisa e vá para a prova.", "Pao"],
	Step.DONE: [GO_TO_SCHOOL, "Vá para a faculdade: a prova é às 10h.", "PortaDeSaida"],
}
const PHONE_DIALOGUE: String = "caio_mensagem"
## O marco de quem leu a mensagem do Caio e o de quem comeu.
const PHONE_FLAG: StringName = &"leu_o_celular"
const ATE_FLAG: StringName = ItemActions.ATE_FLAG
## O marco que libera a porta de saída.
const DONE_FLAG: StringName = &"cafe_tomado"
const DONE_MILESTONE: StringName = &"marco_cafe_tomado"
## O pão da mesa: devolve a vida que o item pão devolve ao ser comido.
const BREAD_ID: StringName = &"pao"
const BREAD_LINE: String = "Pão de ontem. Serve."
const SHOWER_FADE: float = 0.4
const SHOWER_DARK: float = 0.8
const TV_TEXT: String = (
	"...há 66 milhões de anos, um asteroide de cerca de dez quilômetros atingiu o que hoje"
	+ " é o México, e em pouco tempo três quartos das espécies do planeta desapareceram..."
)
## O nome da TV na caixa de diálogo.
const TV_NAME: String = "TV"
const TV_REPLY: String = "Ainda bem que isso foi há 66 milhões de anos."

var _reading: bool = false


func _setup() -> void:
	(piece("Chuveiro") as Interactable).interacted.connect(_on_shower)
	(piece("TV") as Interactable).interacted.connect(_on_tv)
	(piece("Celular") as Interactable).interacted.connect(_on_phone)
	(piece("Pao") as Interactable).interacted.connect(_on_bread)
	(piece("PassouPelaSala") as TriggerZone).entered.connect(_on_tv)
	# Antes do save do começo, para ele já guardar o objetivo.
	if not from_save:
		Story.set_objective(_objective(Step.PHONE))


func _start() -> void:
	Story.state.changed.connect(_check_morning)
	if Story.state.has_flag(ATE_FLAG):
		remove_piece(piece("Pao"))
	_check_morning()
	if not from_save:
		_play_opening()


## O passo da manhã para quem leu o celular (`read`) e comeu (`ate`). Comer basta para
## sair: o celular é o motivo, e não uma trava. O(1).
static func morning_step(read: bool, ate: bool) -> Step:
	if ate:
		return Step.DONE
	if read:
		return Step.EAT
	return Step.PHONE


## Diz se o café da manhã da cena já terminou (a porta liberou).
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
	Notices.post(InputPrompts.move_hint("mover", InputDevice.is_gamepad()))


# Chamado a cada mudança da história. O marco de fim faz a chamada seguinte parar logo.
func _check_morning() -> void:
	var state := Story.state
	if state.has_flag(DONE_FLAG):
		return
	var step := morning_step(state.has_flag(PHONE_FLAG), state.has_flag(ATE_FLAG))
	if step != Step.DONE:
		Story.set_objective(_objective(step))
		return
	state.set_flag(DONE_FLAG)
	Story.set_objective(_objective(Step.DONE))
	Story.reach_milestone(DONE_MILESTONE)


# O objetivo do passo, com a seta até a peça dele.
func _objective(step: Step) -> Objective:
	var info: Array = STEPS[step]
	var objective := Objective.new(info[0] as StringName, info[1] as String)
	var target := piece(info[2] as String) as Node2D
	if target != null:
		objective.at(target.global_position / GameConfig.PX_PER_M)
	return objective


# A mensagem do Caio: o motivo do dia (a prova) e o café que ele vai levar.
func _on_phone(_by: Player) -> void:
	if _reading:
		return
	_reading = true
	await talk(PHONE_DIALOGUE)
	_reading = false
	Story.state.set_flag(PHONE_FLAG)


# O café da manhã: o pão da mesa, comido na hora, sem menu.
func _on_bread(_by: Player) -> void:
	if Story.state.has_flag(ATE_FLAG):
		return
	var bread := ItemCatalog.find(BREAD_ID)
	if bread != null:
		player.survivor.health.heal_slowly(bread.meal_heal)
	remove_piece(piece("Pao"))
	say([you(BREAD_LINE)])
	Story.state.set_flag(ATE_FLAG)


# A tela escurece por um instante e volta.
func _on_shower(_by: Player) -> void:
	if not cutscene.has_control():
		return
	cutscene.set_control(false)
	await cutscene.fade_out(SHOWER_FADE)
	await cutscene.wait(SHOWER_DARK)
	await cutscene.fade_in(SHOWER_FADE)
	cutscene.set_control(true)
	say([you("Agora sim.")])


# O documentário fala primeiro; o protagonista responde depois, na mesma conversa. Passar
# pela sala liga a TV sozinha uma vez; depois, dá para ver de novo.
func _on_tv(_by: Player) -> void:
	say([line(TV_NAME, TV_TEXT), you(TV_REPLY)])
