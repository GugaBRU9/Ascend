extends GameLevel
## Cena 5: o estacionamento do campus, por volta das 10h20. Ensina a atacar (com o pé de
## cabra) e a passar por passagens estreitas (MV07).
##
## O céu está amarelo e o pó continua caindo. O portão principal virou um funil de gente e
## de infectados; o Caio conhece um buraco na grade, atrás do restaurante universitário, e
## vai na frente mostrando o caminho. A moça da cantina está parada na frente do buraco.
## Perto dela, a Lia manda cobrir o nariz e diz a regra: quem respirou o pó virou; não
## pode deixar arranhar nem morder. A moça vira, devagar. Um pé de cabra está no chão, ao
## lado do buraco: pegá-lo mostra o botão de atacar, e ela cai em dois ou três golpes.
## Depois, dois infectados vêm por trás: dá para lutar ou contornar pelos carros.
##
## O protagonista chega de mão vazia. Num save antigo de quem saiu sozinho pela escada
## principal, o Caio e a Lia já estão no grupo quando a cena abre.

const TITLE: String = "Dia 0, por volta das 10h20"
const SUBTITLE: String = (
	"O céu está amarelo, e o pó continua caindo. Gente correndo para todos os lados, carros"
	+ " batendo, alarmes, gritos."
)
const LEAVE_CAMPUS: StringName = &"sair_do_campus"
const TAKE_CROWBAR: StringName = &"pegar_o_pe_de_cabra"
const DOWN_THE_GIRL: StringName = &"derrubar_a_moca"
const ARRIVED_MILESTONE: StringName = &"marco_chegou_ao_estacionamento"
## A moça da cantina caiu: o buraco na grade está livre.
const GIRL_DOWN_MILESTONE: StringName = &"marco_moca_derrubada"
const REGROUPED_FLAG: StringName = &"grupo_refeito"
const ALONE_FLAG: StringName = &"saiu_sozinho"
const LOOKED_BACK_FLAG: StringName = &"olhou_para_tras"
const COVERED_FLAG: StringName = &"cobriu_o_nariz"
const LEFT_MILESTONE: StringName = &"marco_saiu_do_campus"
const NEXT_PLACE: StringName = &"avenida"
const NEXT_ENTRY: StringName = &"campus"
const CAIO: StringName = &"caio"
const LIA: StringName = &"lia"
const GIRL_PATH: String = "res://data/enemies/moca_da_cantina.tres"
const HOLE_LINE: String = (
	"Tem um buraco na grade, atrás do restaurante universitário. Todo mundo da república" + " usa."
)
const RULE_LINE: String = "Quem respirou o pó virou. Não deixa arranhar, não deixa morder."
const CROWBAR_LINE: String = "O pé de cabra! Ali no chão!"
const PAIR_LINE: String = "Mais dois, atrás! Bate ou dá a volta pelos carros!"
## Onde fica o buraco na grade (e a moça, na frente dele), e onde o Caio espera enquanto
## ela está de pé.
const HOLE_SPOT := Vector2(33.6, 12.7)
const CAIO_WAIT := Vector2(28.2, 14.2)
## A multidão do portão: enxerga pouco, para não sair atrás de quem passa de longe.
const GATE_CROWD := Vector2(18.0, 16.6)
const GATE_CROWD_SIZE: int = 8
const GATE_CROWD_SPREAD: float = 2.2
const GATE_CROWD_VISION_M: float = 5.0
## Os dois que vêm por trás depois da moça.
const PAIR_SPOTS: Array[Vector2] = [Vector2(22.0, 14.5), Vector2(23.5, 17.0)]

var _guiding: bool = false
var _girl: Infected
var _girl_turning: bool = false


func _setup() -> void:
	(piece("PertoDaMoca") as TriggerZone).entered.connect(_on_near_the_girl)
	(piece("PassouPelaGrade") as TriggerZone).entered.connect(_on_through_the_fence)
	(piece("PeDeCabra") as Interactable).interacted.connect(_on_crowbar)
	enemies.enemy_died.connect(_on_infected_died)


func _start() -> void:
	var state := Story.state
	enemies.spawn_horde(_gate_crowd_data(), GATE_CROWD, GATE_CROWD_SIZE, GATE_CROWD_SPREAD)
	if player.armed:
		remove_piece(piece("PeDeCabra"))
	if state.has_flag(GIRL_DOWN_MILESTONE):
		remove_piece(piece("Moca"))
		(piece("PertoDaMoca") as TriggerZone).armed = false
	_ensure_group()
	if not state.has_flag(ARRIVED_MILESTONE):
		Story.reach_milestone(ARRIVED_MILESTONE)
		_set_leave_objective()
		await _play_opening()
	else:
		_set_leave_objective()
	_guide_to_the_hole()


## A moça da cantina depois de virar (nula antes disso e depois de cair).
func girl() -> Infected:
	return _girl


func _play_opening() -> void:
	cutscene.set_control(false)
	cutscene.cover()
	cutscene.show_title(TITLE, SUBTITLE)
	await cutscene.wait(2.8)
	cutscene.clear_title()
	await cutscene.fade_in(1.0)
	cutscene.set_control(true)
	if Story.state.has_flag(LOOKED_BACK_FLAG):
		await say([line("", "(No térreo, as batidas na porta pararam.)")])


# Num save antigo de quem saiu sozinho, o grupo se refaz sem cena: o Caio e a Lia já
# estão juntos (a variante saiu do prólogo).
func _ensure_group() -> void:
	var state := Story.state
	if not state.has_flag(ALONE_FLAG) or state.has_flag(REGROUPED_FLAG):
		return
	for companion_id: StringName in [CAIO, LIA]:
		join_party(companion_id)
	state.set_flag(REGROUPED_FLAG)


func _gate_crowd_data() -> InfectedData:
	var data := common_infected.duplicate() as InfectedData
	data.vision_range = GATE_CROWD_VISION_M
	return data


func _set_leave_objective() -> void:
	Story.set_objective(
		Objective.new(LEAVE_CAMPUS, "Saia do campus pelo buraco na grade.").at(HOLE_SPOT)
	)


# O Caio diz o caminho numa conversa e vai na frente; enquanto a moça está de pé, ele para
# antes dela. A seta do objetivo guia o jogador; o Caio não fica chamando.
func _guide_to_the_hole() -> void:
	var caio := party.member(CAIO)
	if caio == null or _guiding:
		return
	_guiding = true
	caio.guide_to(HOLE_SPOT if Story.state.has_flag(GIRL_DOWN_MILESTONE) else CAIO_WAIT)
	say([from(CAIO, HOLE_LINE)])


# A moça da cantina, coberta de pó, na frente do buraco: a mão se mexe e a cabeça vira. A
# Lia manda cobrir o nariz e diz a regra; a moça vira, devagar.
func _on_near_the_girl(_by: Player) -> void:
	if _girl_turning or Story.state.has_flag(GIRL_DOWN_MILESTONE):
		return
	_girl_turning = true
	cutscene.set_control(false)
	var moca := piece("Moca") as Npc
	var moca_name := moca.display_name if moca != null else ""
	Story.state.set_flag(COVERED_FLAG)
	# Quem chega sem o pé de cabra ouve do Caio onde ele está, na mesma conversa: depois
	# que ela vira, é luta, e não tem mais conversa.
	await say(
		[
			line(moca_name, "(A mão dela se mexe. A cabeça vira para o grupo.)"),
			from(LIA, "Cobre o nariz! Não respira isso!"),
			you("(Puxa a camiseta por cima do rosto.)"),
			from(LIA, RULE_LINE),
			from(CAIO, CROWBAR_LINE) if not player.armed else null,
		]
	)
	_set_companions_fighting(false)
	_girl = turn_infected(piece("Moca") as Npc, _load_infected(GIRL_PATH))
	cutscene.set_control(true)
	if player.armed:
		_teach_attack()
		return
	var crowbar := piece("PeDeCabra") as Node2D
	var goal := Objective.new(TAKE_CROWBAR, "Pegue o pé de cabra.")
	Story.set_objective(goal.at(crowbar.global_position / GameConfig.PX_PER_M) if crowbar else goal)


func _on_crowbar(_by: Player) -> void:
	remove_piece(piece("PeDeCabra"))
	arm()
	await say([you("(Pega o pé de cabra. Pesado. Frio.)")])
	if _is_alive(_girl):
		_teach_attack()


# O botão de atacar, e o objetivo é derrubar a moça.
func _teach_attack() -> void:
	Notices.post(InputPrompts.hint(InputScheme.ATTACK, "atacar", InputDevice.is_gamepad()))
	Story.set_objective(Objective.new(DOWN_THE_GIRL, "Derrube a moça da cantina.").at(HOLE_SPOT))


func _on_infected_died(infected: Infected) -> void:
	if infected != _girl or _girl == null:
		return
	_girl = null
	_after_the_girl()


# A moça caiu: o buraco está livre, e dois vêm por trás. Lutar ou contornar.
func _after_the_girl() -> void:
	_set_companions_fighting(true)
	Story.reach_milestone(GIRL_DOWN_MILESTONE)
	for spot: Vector2 in PAIR_SPOTS:
		enemies.spawn(common_infected, spot)
	var caio := party.member(CAIO)
	if caio != null:
		caio.guide_to(HOLE_SPOT)
	_set_leave_objective()
	say([from(CAIO, PAIR_LINE)])


# Quem chega à grade sem o pé de cabra (passou pela moça sem pegá-lo) recebe-o do Caio:
# a avenida pede a arma.
func _on_through_the_fence(_by: Player) -> void:
	if not player.armed:
		arm()
		say([from(CAIO, "(Pega o pé de cabra do chão e te entrega.)", true)])
	Story.reach_milestone(LEFT_MILESTONE)
	_on_travel_requested(NEXT_PLACE, NEXT_ENTRY)


func _set_companions_fighting(value: bool) -> void:
	for member: Companion in party.members():
		member.fights = value


func _is_alive(infected: Infected) -> bool:
	return is_instance_valid(infected) and infected.active and not infected.brain.is_dead()
