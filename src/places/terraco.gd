extends GameLevel
## Cena 11: o terraço, do pôr do sol até a noite. A cena mais calma do prólogo, sem combate:
## o jogador anda pelo parapeito e olha a cidade, e cada ponto de interesse mostra uma
## parte do desastre. Depois de ver tudo, escurece. O Caio e a Lia dormem atrás da caixa
## d'água, e o único ponto de interesse que sobra é o próprio braço: a mancha. Olhar para
## ela abre a tela de evolução pela primeira vez (RF12). Fim do prólogo.

const SEE: StringName = &"ver_a_cidade"
const ARM: StringName = &"olhar_o_braco"
const ARRIVED_MILESTONE: StringName = &"marco_terraco"
const NIGHT_MILESTONE: StringName = &"marco_anoitecer"
const END_MILESTONE: StringName = &"marco_fim_do_prologo"
const END_FLAG: StringName = &"prologo_concluido"
const LIA_HEARD_FLAG: StringName = &"ouviu_a_lia_no_terraco"
const CAIO: StringName = &"caio"
const LIA: StringName = &"lia"
const LIA_DIALOGUE: String = "lia_terraco"
## Os pontos que contam para escurecer (a fala da Lia também conta).
const VIEWS: Array[String] = ["PortaDeFerro", "Centro", "Mineirao", "Lagoa", "Ruas", "Oeste", "Sul"]
const CAIO_WEST := Vector2(1.6, 10.0)
const LIA_SPOT := Vector2(14.0, 10.5)
const SLEEP_SPOTS: Array[Vector2] = [Vector2(18.4, 6.8), Vector2(19.8, 6.8)]
const SUNSET_LIGHT := Color(0.94, 0.79, 0.63)
const NIGHT_LIGHT := Color(0.3, 0.27, 0.4)
## O bairro aberto, depois do prólogo (etapa 10.6).
const NEXT_PLACE: StringName = &"bairro"
const NEXT_ENTRY: StringName = &"inicio"
const NIGHT_LINES: Array[String] = [
	"(Nenhuma janela acesa. Nenhum poste. Nenhum farol.)",
	"(As únicas luzes da cidade são os incêndios.)",
	"(Das ruas sobe um murmúrio contínuo e molhado. De milhares deles.)",
]
const ARM_LINES: Array[String] = [
	"(A mancha cobre o antebraço inteiro, do pulso ao cotovelo, num desenho de veias.)",
	"(Está quente. Pulsa no ritmo do coração.)",
	"O arranhão do Caio continua só um arranhão.",
	"E na escada, eles pareciam lentos. Não. Era eu que estava rápido.",
]

var _seen: Dictionary = {}
var _night: bool = false
var _arm_seen: bool = false


func _setup() -> void:
	for view_name: String in VIEWS:
		var view := piece(view_name) as PointOfInterest
		view.examined.connect(_on_view.bind(view_name))
	(piece("Braco") as Interactable).interacted.connect(_on_arm)
	dialogue_finished.connect(_on_dialogue_finished)


func _start() -> void:
	var light := piece("Ceu") as CanvasModulate
	if Story.state.has_flag(NIGHT_MILESTONE):
		light.color = NIGHT_LIGHT
		_nightfall_done()
		return
	light.color = SUNSET_LIGHT
	if not Story.state.has_flag(ARRIVED_MILESTONE):
		Story.reach_milestone(ARRIVED_MILESTONE)
		await _arrive()
	_place_companions()
	_guide_views()


## Quantos pontos já foram vistos (a fala da Lia conta como um).
func seen_count() -> int:
	return _seen.size() + (1 if Story.state.has_flag(LIA_HEARD_FLAG) else 0)


## Quantos pontos é preciso ver para escurecer.
func views_needed() -> int:
	return VIEWS.size() + 1


func is_night() -> bool:
	return _night


# O protagonista sobe de dois em dois e passa pela porta de ferro; o Caio trava a porta com
# um cano enferrujado. A porta treme. E aguenta.
func _arrive() -> void:
	cutscene.set_control(false)
	cutscene.cover()
	cutscene.show_title("Dia 1, pôr do sol")
	await cutscene.wait(1.8)
	cutscene.clear_title()
	await cutscene.fade_in(0.8)
	var door := piece("PortaDeFerro") as Node2D
	var caio := party.member(CAIO)
	SpeechBubble.say_on(caio if caio != null else player, "(Trava a porta com um cano.)", 2.0)
	await cutscene.wait(1.6)
	for _knock: int in 2:
		SpeechBubble.say_on(door, "TUM.", 0.9)
		camera.shake(DEBRIS_SHAKE * 0.7)
		await cutscene.wait(1.0)
	SpeechBubble.say_on(player, "(A porta treme. E aguenta.)", 2.4)
	await cutscene.wait(1.8)
	cutscene.set_control(true)


func _place_companions() -> void:
	var caio := party.member(CAIO)
	if caio != null:
		caio.fights = false
		caio.guide_to(CAIO_WEST)
	var lia := party.member(LIA)
	if lia != null:
		lia.fights = false
		lia.guide_to(LIA_SPOT)


func _companion_dialogue(companion_id: StringName) -> String:
	if companion_id == LIA and not _night:
		return LIA_DIALOGUE
	return ""


func _on_view(_by: Player, view_name: String) -> void:
	if _night:
		return
	_seen[view_name] = true
	_check_all_seen()
	_guide_views()


# Quantos pontos faltam, com a seta no próximo; vistos todos, falta ouvir a Lia (como o
# café da cena 1, a condição escondida vira o objetivo).
func _guide_views() -> void:
	if _night:
		return
	for view_name: String in VIEWS:
		if not _seen.has(view_name):
			var text := "Olhe a cidade do parapeito: %d de %d." % [seen_count(), views_needed()]
			var spot := piece(view_name) as Node2D
			var objective := Objective.new(SEE, text)
			Story.set_objective(objective.at(spot.global_position / GameConfig.PX_PER_M))
			return
	if not Story.state.has_flag(LIA_HEARD_FLAG):
		Story.set_objective(Objective.new(SEE, "Fale com a Lia, no parapeito.").at(LIA_SPOT))


func _on_dialogue_finished(dialogue_id: StringName) -> void:
	if String(dialogue_id) == LIA_DIALOGUE:
		_check_all_seen()
		_guide_views()


func _check_all_seen() -> void:
	if _night or seen_count() < views_needed():
		return
	_nightfall()


# O anoitecer, sem controle.
func _nightfall() -> void:
	_night = true
	cutscene.set_control(false)
	await cutscene.wait(2.0)
	create_tween().tween_property(piece("Ceu") as CanvasModulate, "color", NIGHT_LIGHT, 4.0)
	for line: String in NIGHT_LINES:
		SpeechBubble.say_on(player, line, 3.0)
		await cutscene.wait(3.0)
	SpeechBubble.say_on(
		player, "O mundo acabou. E a gente vai ter que sobreviver ao que sobrou dele.", 4.0
	)
	await cutscene.wait(4.0)
	await cutscene.fade_out(0.8)
	Story.reach_milestone(NIGHT_MILESTONE)
	_nightfall_done()
	await cutscene.fade_in(0.8)
	cutscene.set_control(true)


# O Caio e a Lia dormem atrás da caixa d'água; só sobra o braço.
func _nightfall_done() -> void:
	_night = true
	var index := 0
	for member_id: StringName in [CAIO, LIA]:
		var member := party.member(member_id)
		if member != null:
			member.fights = false
			member.stop_guiding()
			member.global_position = SLEEP_SPOTS[index] * GameConfig.PX_PER_M
			member.reset_physics_interpolation()
			member.guide_to(SLEEP_SPOTS[index])
		index += 1
	for view_name: String in VIEWS:
		var view := piece(view_name) as PointOfInterest
		for child: Node in view.get_children():
			if child is Interactable:
				(child as Interactable).enabled = false
	(piece("Braco") as Interactable).enabled = true
	var arm := piece("Braco") as Node2D
	Story.set_objective(
		Objective.new(ARM, "O próprio braço.").at(arm.global_position / GameConfig.PX_PER_M)
	)


# A mancha abre a tela de evolução pela primeira vez.
func _on_arm(_by: Player) -> void:
	if _arm_seen:
		return
	_arm_seen = true
	cutscene.set_control(false)
	for line: String in ARM_LINES:
		SpeechBubble.say_on(player, line, 3.2)
		await cutscene.wait(3.2)
	cutscene.set_control(true)
	Story.state.set_flag(END_FLAG)
	awaken()
	Story.reach_milestone(END_MILESTONE)
	menus.character.closed.connect(_end_of_prologue, CONNECT_ONE_SHOT)
	if not menus.character.open_tab(CharacterMenu.Tab.EVOLUTION):
		menus.character.closed.disconnect(_end_of_prologue)
		_end_of_prologue()


func _end_of_prologue() -> void:
	cutscene.set_control(false)
	await cutscene.fade_out(1.2)
	cutscene.show_title("Fim do prólogo.")
	await cutscene.wait(3.0)
	cutscene.clear_title()
	_on_travel_requested(NEXT_PLACE, NEXT_ENTRY)
