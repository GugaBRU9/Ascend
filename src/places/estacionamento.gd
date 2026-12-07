extends GameLevel
## Cena 5: o estacionamento do campus, por volta das 10h20. Ensina a agachar e a passar
## por passagens estreitas (MV07).
##
## O céu está amarelo e o pó continua caindo. O portão principal virou um funil de gente e
## de infectados; o Caio conhece um buraco na grade, atrás do restaurante universitário, e
## vai na frente mostrando o caminho. Perto da moça da cantina, a Lia manda cobrir o nariz.
##
## Quem saiu sozinho chega primeiro, pela escada principal; pouco depois, o Caio e a Lia
## aparecem pela escada de incêndio, sem o professor, e o grupo segue junto.

const TITLE: String = "Dia 0, por volta das 10h20"
const SUBTITLE: String = (
	"O céu está amarelo, e o pó continua caindo. Gente correndo para todos os lados, carros"
	+ " batendo, alarmes, gritos."
)
const LEAVE_CAMPUS: StringName = &"sair_do_campus"
const ARRIVED_MILESTONE: StringName = &"marco_chegou_ao_estacionamento"
const REGROUPED_FLAG: StringName = &"grupo_refeito"
const ALONE_FLAG: StringName = &"saiu_sozinho"
const LOOKED_BACK_FLAG: StringName = &"olhou_para_tras"
const COVERED_FLAG: StringName = &"cobriu_o_nariz"
const LEFT_MILESTONE: StringName = &"marco_saiu_do_campus"
const NEXT_PLACE: StringName = &"avenida"
const NEXT_ENTRY: StringName = &"campus"
const CAIO: StringName = &"caio"
const LIA: StringName = &"lia"
const HOLE_LINE: String = (
	"Tem um buraco na grade, atrás do restaurante universitário. Todo mundo da república" + " usa."
)
const WANDER_LINE: String = "É pro outro lado, cara. A grade!"
## Onde o Caio espera, junto ao buraco na grade, e por onde os dois chegam na variante.
const HOLE_SPOT := Vector2(33.6, 12.7)
const FIRE_DOOR := Vector2(4.0, 2.4)
## Quanto o grupo demora a aparecer, na variante, em segundos.
const LATE_ARRIVAL: float = 6.0
## A multidão do portão e os infectados soltos pelo estacionamento.
const GATE_CROWD := Vector2(18.0, 16.6)
const GATE_CROWD_SIZE: int = 8
const GATE_CROWD_SPREAD: float = 2.2
const LOOSE_INFECTED: Array[Vector2] = [Vector2(10.0, 8.5), Vector2(27.0, 13.5)]

var _guide_call: GuideCall


func _setup() -> void:
	(piece("PertoDaMoca") as TriggerZone).entered.connect(_on_near_the_girl)
	(piece("PassouPelaGrade") as TriggerZone).entered.connect(_on_through_the_fence)


func _start() -> void:
	enemies.spawn_horde(common_infected, GATE_CROWD, GATE_CROWD_SIZE, GATE_CROWD_SPREAD)
	for spot: Vector2 in LOOSE_INFECTED:
		enemies.spawn(common_infected, spot)
	Story.set_objective(
		Objective.new(LEAVE_CAMPUS, "Saia do campus pelo buraco na grade.").at(HOLE_SPOT)
	)
	var waiting := Story.state.has_flag(ALONE_FLAG) and not Story.state.has_flag(REGROUPED_FLAG)
	if not Story.state.has_flag(ARRIVED_MILESTONE):
		Story.reach_milestone(ARRIVED_MILESTONE)
		await _play_opening()
	if waiting:
		await cutscene.wait(LATE_ARRIVAL)
		await _regroup()
	_guide_to_the_hole()


## O aviso de quem se afasta do caminho, enquanto o Caio guia.
func guide_call() -> GuideCall:
	return _guide_call


func _play_opening() -> void:
	cutscene.set_control(false)
	cutscene.cover()
	cutscene.show_title(TITLE, SUBTITLE)
	await cutscene.wait(2.8)
	cutscene.clear_title()
	await cutscene.fade_in(1.0)
	cutscene.set_control(true)
	if Story.state.has_flag(LOOKED_BACK_FLAG) and not Story.state.has_flag(ALONE_FLAG):
		Notices.post("No térreo, as batidas na porta pararam.")


# A variante de quem saiu sozinho: o Caio e a Lia chegam pela escada de incêndio.
func _regroup() -> void:
	cutscene.set_control(false)
	for companion_id: StringName in [CAIO, LIA]:
		var companion := join_party(companion_id)
		if companion != null:
			companion.global_position = FIRE_DOOR * GameConfig.PX_PER_M
			companion.reset_physics_interpolation()
	Story.state.set_flag(REGROUPED_FLAG)
	await cutscene.wait(1.2)
	await talk("caio_foi_embora")
	cutscene.set_control(true)


func _guide_to_the_hole() -> void:
	var caio := party.member(CAIO)
	if caio == null or _guide_call != null:
		return
	SpeechBubble.say_on(caio, HOLE_LINE, 4.0)
	caio.guide_to(HOLE_SPOT)
	_guide_call = GuideCall.new(caio, player, WANDER_LINE)
	add_child(_guide_call)


# A moça da cantina, coberta de pó: a mão se mexe e a cabeça vira para o grupo.
func _on_near_the_girl(by: Player) -> void:
	(piece("Moca") as Npc).say("(A mão dela se mexe. A cabeça vira para o grupo.)")
	var lia := party.member(LIA)
	if lia == null:
		return
	await cutscene.wait(1.2)
	SpeechBubble.say_on(lia, "Cobre o nariz! Não respira isso!")
	await cutscene.wait(1.6)
	if is_instance_valid(by):
		SpeechBubble.say_on(by, "(Puxa a camiseta por cima do rosto.)")
	Story.state.set_flag(COVERED_FLAG)


func _on_through_the_fence(_by: Player) -> void:
	Story.reach_milestone(LEFT_MILESTONE)
	_on_travel_requested(NEXT_PLACE, NEXT_ENTRY)
