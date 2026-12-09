extends GameLevel
## Cena 11: o terraço, do pôr do sol até a noite. A cena mais calma do prólogo, sem combate:
## o jogador anda pelo parapeito e olha a cidade, e cada ponto de interesse mostra uma
## parte do desastre. Depois de ver tudo, escurece. O Caio e a Lia dormem atrás da caixa
## d'água, e o único ponto de interesse que sobra é o próprio braço: a mancha. Olhar para
## ela a desperta e abre a tela de evolução pela primeira vez (RF12).
##
## Depois, a primeira extração, com roteiro: a mancha puxa para o corpo de um infectado
## caído junto do parapeito, e dele sai o primeiro fragmento (o pó endurecido de quem
## virou, que só a mancha sente), direto para a mochila. Na madrugada, um alarme longe tira
## a horda da escada, e o grupo sai pela escada de incêndio para o telhado do vizinho. Fim
## do prólogo; o bairro abre no dia 2, de manhã.

const SEE: StringName = &"ver_a_cidade"
const ARM: StringName = &"olhar_o_braco"
const ARRIVED_MILESTONE: StringName = &"marco_terraco"
const NIGHT_MILESTONE: StringName = &"marco_anoitecer"
const END_MILESTONE: StringName = &"marco_fim_do_prologo"
const END_FLAG: StringName = &"prologo_concluido"
const EXTRACT: StringName = &"extrair_o_fragmento"
const FRAGMENT_MILESTONE: StringName = &"marco_primeiro_fragmento"
## O primeiro fragmento: Força I, passivo (o tipo que o infectado comum deixa).
const FIRST_FRAGMENT_TYPE: EvolutionType.Kind = EvolutionType.Kind.STRENGTH
const FIRST_FRAGMENT_POWER: int = 1
## Onde o corpo está caído, perto do parapeito oeste, em metros.
const BODY_SPOT := Vector2(5.5, 6.4)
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
const PULL_LINE: String = "(A mancha puxa. Como um ímã, na direção do corpo caído.)"
const EXTRACT_LINES: Array[String] = [
	"(Debaixo da pele dele, um caroço cinza, duro como pedra. Sai na mão.)",
	"É o pó. Endurecido. O que fez ele virar.",
	"(Ninguém mais sentiria. Só a mancha. E ela quer mais.)",
]
const EXIT_LINES: Array[String] = [
	"(Madrugada. Longe, um alarme de carro dispara.)",
	"(Atrás da porta de ferro, os passos descem a escada. Todos atrás do barulho.)",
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
var _fragment: ItemPickup
var _leaving: bool = false


func _setup() -> void:
	for view_name: String in VIEWS:
		var view := piece(view_name) as PointOfInterest
		view.examined.connect(_on_view.bind(view_name))
	(piece("Braco") as Interactable).interacted.connect(_on_arm)
	dialogue_finished.connect(_on_dialogue_finished)
	items.collected.connect(_on_collected)


func _start() -> void:
	var light := piece("Ceu") as CanvasModulate
	if Story.state.has_flag(NIGHT_MILESTONE):
		light.color = NIGHT_LIGHT
		_nightfall_done()
		_resume_after_the_arm()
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


## O primeiro fragmento, no chão junto do corpo, enquanto não foi extraído.
func fragment_pickup() -> ItemPickup:
	return _fragment if is_instance_valid(_fragment) else null


## O primeiro fragmento do jogo, sempre o mesmo.
static func first_fragment() -> Fragment:
	return Fragment.new(FIRST_FRAGMENT_TYPE, Fragment.Trigger.PASSIVE, FIRST_FRAGMENT_POWER)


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
	for view_name: String in VIEWS + ["Corpo"]:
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
	menus.character.closed.connect(_start_extraction, CONNECT_ONE_SHOT)
	if not menus.character.open_tab(CharacterMenu.Tab.EVOLUTION):
		menus.character.closed.disconnect(_start_extraction)
		_start_extraction()


# Quem carrega um save depois do braço: a extração, ou a saída se ela já foi feita. Saves
# de antes da mancha despertar no terraço despertam aqui.
func _resume_after_the_arm() -> void:
	var state := Story.state
	if not state.has_flag(END_MILESTONE):
		return
	_arm_seen = true
	(piece("Braco") as Interactable).enabled = false
	if not is_awake():
		awaken()
	if state.has_flag(FRAGMENT_MILESTONE):
		_leave_the_roof()
	else:
		_start_extraction()


# A mancha puxa para o corpo caído: o fragmento fica no chão ao lado dele, com o botão
# de extrair.
func _start_extraction() -> void:
	(piece("Braco") as Interactable).enabled = false
	SpeechBubble.say_on(player, PULL_LINE, 3.0)
	Story.set_objective(
		Objective.new(EXTRACT, "Extraia o que a mancha sente no corpo.").at(BODY_SPOT)
	)
	if not is_instance_valid(_fragment):
		_fragment = items.place(first_fragment().item(), 1, BODY_SPOT)


func _on_collected(item: ItemData, _count: int) -> void:
	if item == null or item.id != first_fragment().item_id() or _leaving:
		return
	if Story.state.has_flag(FRAGMENT_MILESTONE):
		return
	_extracted()


# O que é o fragmento, em três falas curtas; depois, a saída. O marco vem antes das falas:
# o save automático já sai com o fragmento na mochila.
func _extracted() -> void:
	Story.reach_milestone(FRAGMENT_MILESTONE)
	cutscene.set_control(false)
	for line: String in EXTRACT_LINES:
		SpeechBubble.say_on(player, line, 3.0)
		await cutscene.wait(3.0)
	_leave_the_roof()


# A madrugada: um alarme longe tira a horda da escada, e o grupo desce pela escada de
# incêndio até o telhado do vizinho. Fim do prólogo, e o bairro no dia 2.
func _leave_the_roof() -> void:
	if _leaving:
		return
	_leaving = true
	cutscene.set_control(false)
	await cutscene.wait(1.0)
	var door := piece("PortaDeFerro") as Node2D
	for line: String in EXIT_LINES:
		SpeechBubble.say_on(door, line, 3.0)
		await cutscene.wait(3.0)
	var lia := party.member(LIA)
	SpeechBubble.say_on(
		lia if lia != null else player, "Agora. Pela escada de incêndio, pro prédio do lado.", 3.0
	)
	await cutscene.wait(3.0)
	await cutscene.fade_out(1.2)
	cutscene.show_title("Fim do prólogo.")
	await cutscene.wait(3.0)
	cutscene.clear_title()
	_on_travel_requested(NEXT_PLACE, NEXT_ENTRY)
