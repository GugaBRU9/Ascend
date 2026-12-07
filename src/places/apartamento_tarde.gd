extends GameLevel
## Cena 7, parte 4: a barricada, no apartamento, à tarde. Ensina a montar barricadas (SB10).
##
## O jogador empurra contra a porta o sofá, a mesa e a geladeira. Os móveis pesados se
## arrastam devagar (MV09), e o Caio e a Lia ajudam. O relógio da sala está parado em
## 10h02. Com a barricada pronta, o grupo finalmente para.
##
## A cena 8 (a primeira noite) continua neste lugar na próxima entrega; até lá, a barricada
## pronta fecha o trecho jogável.

const BARRICADE: StringName = &"montar_a_barricada"
const ARRIVED_MILESTONE: StringName = &"marco_em_casa"
const DONE_MILESTONE: StringName = &"marco_barricada"
const NEXT_PART: String = "a primeira noite"
const CAIO: StringName = &"caio"
const LIA: StringName = &"lia"
## Onde cada móvel fica com a barricada pronta (para quem carrega o save depois dela).
const DONE_SPOTS: Dictionary = {
	"Sofa": Vector2(11.2, 9.95),
	"MesaDaCozinha": Vector2(13.4, 9.6),
	"Geladeira": Vector2(15.45, 9.6),
}

var _done: bool = false


func _setup() -> void:
	barricade().completed.connect(_on_barricade_ready)


func _start() -> void:
	if Story.state.has_flag(DONE_MILESTONE):
		_done = true
		_place_done()
		end_of_stretch(NEXT_PART)
		return
	var target := barricade().global_position / GameConfig.PX_PER_M
	Story.set_objective(
		Objective.new(BARRICADE, "Empurre o sofá, a mesa e a geladeira contra a porta.").at(target)
	)
	if not Story.state.has_flag(ARRIVED_MILESTONE):
		Story.reach_milestone(ARRIVED_MILESTONE)
		var caio := party.member(CAIO)
		if caio != null:
			SpeechBubble.say_on(caio, "A porta não aguenta. Bora tapar com o que der.", 3.5)
	Notices.post("Encoste num móvel pesado e segure a direção para empurrar.")


func barricade() -> Barricade:
	return piece("Barricada") as Barricade


func _on_barricade_ready() -> void:
	if _done:
		return
	_done = true
	Story.reach_milestone(DONE_MILESTONE)
	cutscene.set_control(false)
	await cutscene.wait(0.8)
	var lia := party.member(LIA)
	if lia != null:
		SpeechBubble.say_on(lia, "(Escorrega pela parede até o chão.)", 2.4)
	var caio := party.member(CAIO)
	if caio != null:
		await cutscene.wait(1.0)
		SpeechBubble.say_on(caio, "Pronto. Pronto...", 2.0)
	await cutscene.wait(2.2)
	end_of_stretch(NEXT_PART)


func _place_done() -> void:
	for piece_name: String in DONE_SPOTS:
		var furniture := piece(piece_name) as PushableFurniture
		if furniture != null:
			furniture.global_position = (DONE_SPOTS[piece_name] as Vector2) * GameConfig.PX_PER_M
			furniture.moved.emit()
