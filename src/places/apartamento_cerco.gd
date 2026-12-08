extends GameLevel
## Cena 10, partes 2 a 4: de volta ao apartamento, na tarde do dia 1.
##
## A geladeira volta para a porta. O jogo ensina a usar os itens de cura em si mesmo e nos
## companheiros, com o que sobrou depois dos saqueadores (se o remédio ficou com eles, o
## ferimento continua). O Caio pergunta se vai virar; a Lia diz que não dá para ficar ali e
## propõe o terraço. Então o cerco, sem controle: o portão do prédio cede e o som deles
## subindo a escada parece uma enxurrada. "Terraço. Agora!"

enum Stage { BARRICADE, HEAL, TALK, SIEGE, DONE }

const BARRICADE: StringName = &"geladeira_na_porta"
const HEAL: StringName = &"tratar_o_grupo"
const ROOF: StringName = &"subir_para_o_terraco"
const ARRIVED_MILESTONE: StringName = &"marco_de_volta_em_casa"
const FRIDGE_MILESTONE: StringName = &"marco_geladeira"
const HEALED_MILESTONE: StringName = &"marco_curativos"
const PLAN_FLAG: StringName = &"plano_do_terraco"
const SIEGE_MILESTONE: StringName = &"marco_cerco"
const NEXT_PLACE: StringName = &"predio_surto"
const NEXT_ENTRY: StringName = &"porta_apartamento"
const LIA: StringName = &"lia"
const FRIDGE_ASIDE := Vector2(15.45, 6.6)
const DUSK_LIGHT := Color(0.93, 0.8, 0.66)
const HEAL_TIP: String = "Na mochila, escolha um remédio e use em você ou num companheiro."
const SIEGE_LINES: Array[String] = [
	"(Um estrondo de ferro lá embaixo.)",
	"(Depois outro.)",
	"(Pela janela: dezenas deles se jogando contra o portão do prédio.)",
	"(O portão entorta a cada empurrão. E cede.)",
	"(O som deles subindo a escada parece uma enxurrada.)",
]

var _stage: Stage = Stage.BARRICADE
var _heal_check: Timer


func _setup() -> void:
	barricade().completed.connect(_on_fridge_in_place)
	_heal_check = Timer.new()
	_heal_check.wait_time = 0.5
	_heal_check.timeout.connect(_check_healing)
	add_child(_heal_check)


func _start() -> void:
	(piece("Luz") as CanvasModulate).color = DUSK_LIGHT
	_stage = stage_from_story()
	if not Story.state.has_flag(ARRIVED_MILESTONE):
		Story.reach_milestone(ARRIVED_MILESTONE)
	_enter(_stage)


## A parte da tarde em que a história está, pelos marcos.
static func stage_from_story() -> Stage:
	var state := Story.state
	if state.has_flag(SIEGE_MILESTONE):
		return Stage.DONE
	if state.has_flag(PLAN_FLAG):
		return Stage.SIEGE
	if state.has_flag(HEALED_MILESTONE):
		return Stage.TALK
	return Stage.HEAL if state.has_flag(FRIDGE_MILESTONE) else Stage.BARRICADE


func stage() -> Stage:
	return _stage


func barricade() -> Barricade:
	return piece("Barricada") as Barricade


func _enter(next: Stage) -> void:
	_stage = next
	match next:
		Stage.BARRICADE:
			_aim(BARRICADE, "Empurre a geladeira de volta para a porta.", "Barricada")
		Stage.HEAL:
			_place_fridge(barricade().global_position / GameConfig.PX_PER_M + Vector2(1.6, 0.0))
			_start_healing()
		Stage.TALK:
			_place_fridge(barricade().global_position / GameConfig.PX_PER_M + Vector2(1.6, 0.0))
			_talk()
		Stage.SIEGE:
			_siege()
		Stage.DONE:
			_open_the_door()


func _on_fridge_in_place() -> void:
	if _stage != Stage.BARRICADE:
		return
	Story.reach_milestone(FRIDGE_MILESTONE)
	_enter(Stage.HEAL)


func _start_healing() -> void:
	if ItemUse.treatable_injuries(party.survivors()) == 0:
		_healed()
		return
	# Trata-se pela mochila, não no balcão: o objetivo não aponta para lugar nenhum.
	Story.set_objective(
		Objective.new(HEAL, "Trate os ferimentos: abra a mochila e use os remédios no ferido.")
	)
	Notices.post(HEAL_TIP)
	_heal_check.start()


func _check_healing() -> void:
	if ItemUse.treatable_injuries(party.survivors()) > 0:
		return
	_healed()


func _healed() -> void:
	_heal_check.stop()
	if _stage != Stage.HEAL:
		return
	for survivor: Survivor in party.survivors():
		if not survivor.injuries.is_empty():
			Notices.post("Sem remédio para tudo. O ferimento continua.")
			break
	Story.reach_milestone(HEALED_MILESTONE)
	_enter(Stage.TALK)


# "Fala logo. Que eu vou virar." e o plano da Lia.
func _talk() -> void:
	cutscene.set_control(false)
	await cutscene.wait(1.0)
	await talk("caio_virar")
	cutscene.set_control(true)
	if not Story.state.has_flag(PLAN_FLAG):
		Story.state.set_flag(PLAN_FLAG)
	_enter(Stage.SIEGE)


# O cerco, sem controle.
func _siege() -> void:
	cutscene.set_control(false)
	var window := piece("Janela") as Node2D
	for line: String in SIEGE_LINES:
		SpeechBubble.say_on(window, line, 2.6)
		camera.shake(DEBRIS_SHAKE * 0.6)
		await cutscene.wait(2.4)
	var lia := party.member(LIA)
	SpeechBubble.say_on(lia if lia != null else player, "Terraço. Agora!", 2.4)
	await cutscene.wait(1.6)
	await cutscene.fade_out(0.5)
	Story.reach_milestone(SIEGE_MILESTONE)
	_open_the_door()
	await cutscene.fade_in(0.5)
	cutscene.set_control(true)


func _open_the_door() -> void:
	_stage = Stage.DONE
	_place_fridge(FRIDGE_ASIDE)
	var door := piece("PortaDeSaida") as Exit
	door.locked = false
	door.target_place = NEXT_PLACE
	door.target_entry = NEXT_ENTRY
	door.leave_comment = "A escada do terraço fica no fim do corredor."
	_aim(ROOF, "Terraço. Agora!", "PortaDeSaida")


func _place_fridge(at_m: Vector2) -> void:
	var fridge := piece("Geladeira") as PushableFurniture
	if fridge == null:
		return
	fridge.global_position = at_m * GameConfig.PX_PER_M
	fridge.moved.emit()
	refresh_paths()


func _aim(objective_id: StringName, text: String, piece_name: String) -> void:
	var target := (piece(piece_name) as Node2D).global_position / GameConfig.PX_PER_M
	Story.set_objective(Objective.new(objective_id, text).at(target))
