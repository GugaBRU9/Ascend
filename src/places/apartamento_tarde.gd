extends GameLevel
## O apartamento do dia 0 à tarde até o amanhecer do dia 1: o fim da cena 7, a cena 8 e a
## abertura da cena 9.
##
## Cena 7, parte 4 (a barricada, SB10): empurrar contra a porta o sofá, a mesa e a
## geladeira; os móveis se arrastam devagar (MV09), e o Caio e a Lia ajudam. O relógio da
## sala parou em 10h00, na hora da queda (ele atrasa dois minutos).
##
## Cena 8 (a primeira noite): encher tudo que segura água até a torneira secar (a água é um
## recurso que acaba; a pia e a bacia cheias contam, guardadas em casa); a cozinha, passo a
## passo, que ensina o armazém e o crafting: a geladeira tem comida de verdade (pegar e
## guardar), e o fogão a gás, com a frigideira em cima, faz um prato que rende mais; o
## jantar é o primeiro descanso do jogo (salva e gasta 1 água e 1 comida de cada um); a
## conversa no chão, de costas para a barricada; a mancha no braço, na pia do banheiro; e a
## madrugada, com as batidas na porta, até sentar encostado na barricada.
##
## Cena 9, abertura: um alarme na rua tira os infectados da porta, o grupo desfaz a
## barricada e sai para a farmácia.

enum Stage { BARRICADE, WATER, KITCHEN, DINNER, TALK, NIGHT, MORNING }
## O que falta na água, em ordem: o objetivo diz um passo de cada vez (como o café da manhã).
enum WaterStep { GET_CONTAINERS, FILL_CONTAINERS, FILL_SINK, FILL_BASIN, MORE_CONTAINERS }
## O passo da cozinha: pegar na geladeira, cozinhar no fogão, guardar o que sobrou.
enum KitchenStep { TAKE, COOK, STORE, DONE }

const BARRICADE: StringName = &"montar_a_barricada"
const DINNER: StringName = &"jantar"
const KITCHEN_TAKE: StringName = &"cozinha_pegar"
const KITCHEN_COOK: StringName = &"cozinha_cozinhar"
const KITCHEN_STORE: StringName = &"cozinha_guardar"
const SIT_DOWN: StringName = &"sentar_com_o_grupo"
const WASH: StringName = &"lavar_os_bracos"
const SPEND_NIGHT: StringName = &"passar_a_noite"
const PHARMACY: StringName = &"buscar_remedios"
const ARRIVED_MILESTONE: StringName = &"marco_em_casa"
const DONE_MILESTONE: StringName = &"marco_barricada"
const WATER_MILESTONE: StringName = &"marco_agua"
const KITCHEN_MILESTONE: StringName = &"marco_cozinha"
const DINNER_MILESTONE: StringName = &"marco_jantar"
const COOKED_FLAG: StringName = &"cozinhou_no_fogao"
const STORED_FLAG: StringName = &"guardou_na_geladeira"
const TALK_FLAG: StringName = &"conversa_da_noite"
const STAIN_FLAG: StringName = &"mancha_no_braco"
const DAWN_MILESTONE: StringName = &"marco_amanhecer"
const SINK_FLAG: StringName = &"encheu_a_pia"
const BASIN_FLAG: StringName = &"encheu_a_bacia"
## O fogão de casa, no livro da cozinha.
const STOVE: StringName = &"fogao"
const FRIDGE: StringName = &"casa_geladeira"
## A água da pia e da bacia, guardada em casa: entra no jantar como água de verdade.
const HOME_WATER: StringName = &"casa_agua"
## O que a pia e a bacia cheias viram no armazém da água de casa, por marca da história.
const HOME_WATER_ITEMS: Dictionary = {
	&"encheu_a_pia": &"agua_da_pia",
	&"encheu_a_bacia": &"agua_da_bacia",
}
## Ingredientes que vão ao fogão: com um deles na mochila, o passo é cozinhar.
const STOVE_INGREDIENTS: Array[StringName] = [&"ovo", &"pao", &"leite"]
## O ponto de descanso de casa: o jantar.
const HOME_POINT: String = "Casa"
const REST_TIP: String = "Descansar salva o jogo e gasta 1 água e 1 comida de cada um."
const NEXT_PLACE: StringName = &"predio_manha"
const NEXT_ENTRY: StringName = &"porta_apartamento"
const CAIO: StringName = &"caio"
const LIA: StringName = &"lia"
## Quanto a pia e a bacia levam da torneira, em porções.
const SINK_PORTIONS: int = 3
const BASIN_PORTIONS: int = 3
const KNOCK_INTERVAL: float = 3.5
const DAY_LIGHT := Color(1.0, 1.0, 1.0)
const DUSK_LIGHT := Color(0.86, 0.74, 0.62)
const NIGHT_LIGHT := Color(0.44, 0.47, 0.64)
## A noite com a lanterna do homem do carro: as velas ficam para depois.
const LANTERN_LIGHT := Color(0.58, 0.6, 0.72)
const DAWN_LIGHT := Color(0.93, 0.86, 0.78)
## Onde cada móvel fica com a barricada pronta (para quem carrega o save depois dela) e
## onde fica depois de desfeita, de manhã.
const DONE_SPOTS: Dictionary = {
	"Sofa": Vector2(11.2, 9.95),
	"MesaDaCozinha": Vector2(13.4, 9.6),
	"Geladeira": Vector2(15.45, 9.6),
}
const ASIDE_SPOTS: Dictionary = {
	"Sofa": Vector2(7.6, 9.95),
	"MesaDaCozinha": Vector2(14.0, 8.0),
	"Geladeira": Vector2(15.45, 6.6),
}
## Cada passo da água: o `id` do objetivo, o texto e a peça para onde a seta aponta.
const WATER_STEPS: Dictionary = {
	WaterStep.GET_CONTAINERS:
	{
		"id": &"agua_pegar_recipientes",
		"text": "Pegue recipientes: panelas no armário, o balde e a panela de pressão.",
		"target": "Panelas",
	},
	WaterStep.FILL_CONTAINERS:
	{
		"id": &"agua_encher_recipientes",
		"text": "Encha os recipientes na torneira da cozinha.",
		"target": "Torneira",
	},
	WaterStep.FILL_SINK:
	{
		"id": &"agua_encher_a_pia",
		"text": "Tampe o ralo e encha a pia da cozinha.",
		"target": "PiaDaCozinha",
	},
	WaterStep.FILL_BASIN:
	{"id": &"agua_encher_a_bacia", "text": "Encha a bacia de roupa.", "target": "Bacia"},
	WaterStep.MORE_CONTAINERS:
	{
		"id": &"agua_ate_secar",
		"text": "Ainda sai água: pegue mais recipientes e encha até a torneira secar.",
		"target": "Torneira",
	},
}
## Os móveis da barricada e como o objetivo fala deles.
const BARRICADE_PIECES: Dictionary = {
	"Sofa": "o sofá", "MesaDaCozinha": "a mesa", "Geladeira": "a geladeira"
}
## Cada passo da cozinha: o `id` do objetivo, o texto e a peça para onde a seta aponta.
const KITCHEN_STEPS: Dictionary = {
	KitchenStep.TAKE:
	{
		"id": KITCHEN_TAKE,
		"text": "Abra a geladeira e pegue ovos e manteiga.",
		"target": "Armazem",
	},
	KitchenStep.COOK:
	{
		"id": KITCHEN_COOK,
		"text": "No fogão, ponha ovo e manteiga na frigideira e combine.",
		"target": "Fogao",
	},
	KitchenStep.STORE:
	{
		"id": KITCHEN_STORE,
		"text": "Guarde na geladeira o que não vai usar agora (o prato também cabe).",
		"target": "Armazem",
	},
}
const DRAWER_LANTERN: String = "Velas de aniversário e fósforos. Com a lanterna, ficam pra depois."
const STEPS_TEXT: String = "(As batidas param no meio. Passos arrastados descem a escada.)"
const STAIN_LINES: Array[String] = [
	"(A água escorre cinza.)",
	(
		"(No antebraço esquerdo, o pó não sai. Por baixo, uma mancha cinza do tamanho de uma"
		+ " moeda.)"
	),
	"Eu também respirei o pó. Eu estava na mesma sala que o Renan.",
]

var _stage: Stage = Stage.BARRICADE
var _busy: bool = false
var _knocks: Timer
var _guide_queued: bool = false


func _setup() -> void:
	barricade().completed.connect(_on_barricade_ready)
	tap().ran_dry.connect(_on_dry)
	(piece("PiaDaCozinha") as Interactable).interacted.connect(_on_sink)
	(piece("Bacia") as Interactable).interacted.connect(_on_basin)
	(piece("Sentar") as Interactable).interacted.connect(_on_sit)
	(piece("PiaDoBanheiro") as Interactable).interacted.connect(_on_wash)
	for piece_name: String in BARRICADE_PIECES:
		var furniture := piece(piece_name) as PushableFurniture
		if furniture != null:
			furniture.moved.connect(_queue_guide)
	_knocks = _timer(KNOCK_INTERVAL, _knock)
	menus.crafting.crafted.connect(_on_crafted)
	menus.storage.stored.connect(_on_stored)
	menus.rest.rested.connect(_on_rested)


func _start() -> void:
	Story.state.changed.connect(_queue_guide)
	for survivor: Survivor in party.survivors():
		survivor.backpack.changed.connect(_queue_guide)
	_stage = stage_from_story()
	_keep_old_saves()
	_set_the_scene()
	if _stage == Stage.BARRICADE:
		_start_barricade()
		return
	_place(DONE_SPOTS if _stage != Stage.MORNING else ASIDE_SPOTS)
	_enter(_stage)


## A parte da noite em que a história está, pelas flags e pelos marcos.
static func stage_from_story() -> Stage:
	var state := Story.state
	if state.has_flag(DAWN_MILESTONE):
		return Stage.MORNING
	if state.has_flag(TALK_FLAG):
		return Stage.NIGHT
	if state.has_flag(DINNER_MILESTONE):
		return Stage.TALK
	if state.has_flag(KITCHEN_MILESTONE):
		return Stage.DINNER
	if state.has_flag(WATER_MILESTONE):
		return Stage.KITCHEN
	return Stage.WATER if state.has_flag(DONE_MILESTONE) else Stage.BARRICADE


func stage() -> Stage:
	return _stage


## O passo da água: recipientes vazios na mão vão para a torneira; sem nenhum, buscar; com
## os cheios, a pia, a bacia e, por fim, mais recipientes até a torneira secar. O(1).
static func water_step(has_container: bool, has_empty: bool, sink: bool, basin: bool) -> WaterStep:
	if has_empty:
		return WaterStep.FILL_CONTAINERS
	if not has_container:
		return WaterStep.GET_CONTAINERS
	if not sink:
		return WaterStep.FILL_SINK
	if not basin:
		return WaterStep.FILL_BASIN
	return WaterStep.MORE_CONTAINERS


## O passo da cozinha: sem cozinhar, pegar na geladeira (sem ingrediente na mochila) ou ir
## ao fogão; cozinhado, guardar o que sobrou. Os passos não travam: guardar antes de
## cozinhar também vale. O(1).
static func kitchen_step(cooked: bool, stored: bool, has_ingredient: bool) -> KitchenStep:
	if not cooked:
		return KitchenStep.COOK if has_ingredient else KitchenStep.TAKE
	return KitchenStep.DONE if stored else KitchenStep.STORE


## O ponto de descanso de casa, onde é o jantar.
func home_point() -> RestPoint:
	return piece(HOME_POINT) as RestPoint


func barricade() -> Barricade:
	return piece("Barricada") as Barricade


func tap() -> WaterTap:
	return piece("Torneira") as WaterTap


func _start_barricade() -> void:
	_guide_barricade()
	if not Story.state.has_flag(ARRIVED_MILESTONE):
		Story.reach_milestone(ARRIVED_MILESTONE)
		var caio := party.member(CAIO)
		if caio != null:
			SpeechBubble.say_on(caio, "A porta não aguenta. Bora tapar com o que der.", 3.5)
	Notices.post("Encoste num móvel pesado e segure a direção para empurrar.")


func _on_barricade_ready() -> void:
	if _stage != Stage.BARRICADE:
		return
	Story.reach_milestone(DONE_MILESTONE)
	cutscene.set_control(false)
	await cutscene.wait(0.8)
	var lia := party.member(LIA)
	if lia != null:
		SpeechBubble.say_on(lia, "(Escorrega pela parede até o chão.)", 2.4)
	await cutscene.wait(2.4)
	await talk("lia_agua")
	cutscene.set_control(true)
	_enter(Stage.WATER)


func _enter(next: Stage) -> void:
	_stage = next
	# O armário de casa abre a partir da água, também para quem carrega um save depois dela.
	_enable("Panelas")
	# Só o jantar gasta comida de todos; depois, descansar em casa só salva (e cura quem
	# está ferido, como em qualquer ponto de descanso).
	var point := home_point()
	if point != null:
		point.enabled = next >= Stage.DINNER
		point.shared_meal = next == Stage.DINNER
	match next:
		Stage.WATER:
			_light(DAY_LIGHT)
			for piece_name: String in ["Torneira", "PiaDaCozinha", "Bacia", "Panelas", "Balde"]:
				_enable(piece_name)
			_enable("PanelaDePressao")
			_guide_water()
		Stage.KITCHEN:
			_light(DUSK_LIGHT)
			_guide_kitchen()
		Stage.DINNER:
			_light(DUSK_LIGHT)
			_enter_dinner()
		Stage.TALK:
			_light(DUSK_LIGHT)
			_enable("Sentar")
			_aim(SIT_DOWN, "Sente com o grupo, de costas para a barricada.", "Sentar")
		Stage.NIGHT:
			_enter_night()
		Stage.MORNING:
			_enter_morning(false)


# O objetivo é refeito uma vez por quadro, depois de a história ou uma mochila mudar.
func _queue_guide() -> void:
	if _guide_queued:
		return
	_guide_queued = true
	_guide.call_deferred()


func _guide() -> void:
	_guide_queued = false
	match _stage:
		Stage.BARRICADE:
			_guide_barricade()
		Stage.WATER:
			_guide_water()
		Stage.KITCHEN:
			_guide_kitchen()


# Os móveis que faltam encostar na porta, com a seta no primeiro deles.
func _guide_barricade() -> void:
	var inside := barricade().pieces_inside()
	var missing: Array[String] = []
	for piece_name: String in BARRICADE_PIECES:
		var furniture := piece(piece_name) as PushableFurniture
		if furniture != null and not inside.has(furniture):
			missing.append(piece_name)
	if missing.is_empty():
		var door := barricade().global_position / GameConfig.PX_PER_M
		Story.set_objective(Objective.new(BARRICADE, "Encoste bem os móveis na porta.").at(door))
		return
	var names := PackedStringArray()
	for piece_name: String in missing:
		names.append(BARRICADE_PIECES[piece_name] as String)
	var text := "Empurre contra a porta: %s." % ", ".join(names)
	_aim(BARRICADE, text, missing[0])


func _guide_water() -> void:
	var has_container := false
	var has_empty := false
	for survivor: Survivor in party.survivors():
		for slot: int in Backpack.SLOTS:
			var stack := survivor.backpack.stack_at(slot)
			if stack == null or not stack.item.refillable:
				continue
			has_container = true
			has_empty = has_empty or stack.water_left < stack.item.water_portions
	var state := Story.state
	var step := water_step(
		has_container,
		has_empty and not tap().is_dry(),
		state.has_flag(SINK_FLAG),
		state.has_flag(BASIN_FLAG)
	)
	var data := WATER_STEPS[step] as Dictionary
	_aim(data["id"] as StringName, data["text"] as String, data["target"] as String)


func _guide_kitchen() -> void:
	var state := Story.state
	var has_ingredient := false
	for survivor: Survivor in party.survivors():
		for item_id: StringName in STOVE_INGREDIENTS:
			has_ingredient = has_ingredient or survivor.backpack.count_of(item_id) > 0
	var step := kitchen_step(
		state.has_flag(COOKED_FLAG), state.has_flag(STORED_FLAG), has_ingredient
	)
	if step == KitchenStep.DONE:
		_finish_kitchen.call_deferred()
		return
	var data := KITCHEN_STEPS[step] as Dictionary
	_aim(data["id"] as StringName, data["text"] as String, data["target"] as String)


func _finish_kitchen() -> void:
	if _stage != Stage.KITCHEN:
		return
	Story.reach_milestone(KITCHEN_MILESTONE)
	var lia := party.member(LIA)
	if lia != null:
		SpeechBubble.say_on(lia, "Cheiro de comida. Parece um dia normal.", 3.0)
	_enter(Stage.DINNER)


# O fogão de casa fez alguma coisa: o passo de cozinhar está feito.
func _on_crafted(station: CraftStation, _result: ItemData) -> void:
	if station == null or station.station_id != STOVE:
		return
	Story.state.set_flag(COOKED_FLAG)
	_queue_guide()


# Algo foi guardado na geladeira: o passo de guardar está feito.
func _on_stored(cache: SupplyCache, _item: ItemData) -> void:
	if cache == null or cache.storage_id != FRIDGE:
		return
	Story.state.set_flag(STORED_FLAG)
	_queue_guide()


# O jantar é o primeiro descanso: a seta no ponto de descanso, e a dica do que ele faz.
func _enter_dinner() -> void:
	_aim(DINNER, "Jantem: descanse em casa, no ponto de descanso da sala.", HOME_POINT)
	Notices.post(REST_TIP)


# O grupo descansou em casa. No jantar, com água e comida para os três, a noite segue; sem,
# a Lia diz o que falta (o save sai do mesmo jeito, SB08).
func _on_rested(point: RestPoint, result: RestRule.Result) -> void:
	if _stage != Stage.DINNER or point != home_point():
		return
	var lia := party.member(LIA)
	if not result.supplied:
		if lia != null:
			SpeechBubble.say_on(lia, "Não dá pra três. Falta %s." % RestRule.missing_text(result))
		return
	# Antes do save do descanso: ele já sai com o jantar feito.
	Story.state.set_flag(DINNER_MILESTONE)
	if lia != null:
		SpeechBubble.say_on(lia, "Come devagar. Amanhã a gente vê o resto.", 3.0)
	_enter(Stage.TALK)


func _enable(piece_name: String) -> void:
	var interactable := piece(piece_name) as Interactable
	if interactable != null:
		interactable.enabled = true


func _aim(objective_id: StringName, text: String, piece_name: String) -> void:
	var target := (piece(piece_name) as Node2D).global_position / GameConfig.PX_PER_M
	Story.set_objective(Objective.new(objective_id, text).at(target))


func _light(color: Color, time: float = 0.0) -> void:
	var light := piece("Luz") as CanvasModulate
	if light == null:
		return
	if time <= 0.0:
		light.color = color
		return
	create_tween().tween_property(light, "color", color, time)


# A pia e a bacia levam água da mesma caixa do prédio.
func _on_sink(by: Player) -> void:
	_fill_fixed(by, SINK_FLAG, SINK_PORTIONS, "PiaDaCozinha", "A pia cheia até a borda.")


func _on_basin(by: Player) -> void:
	_fill_fixed(by, BASIN_FLAG, BASIN_PORTIONS, "Bacia", "A bacia de lavar roupa, cheia.")


func _fill_fixed(
	by: Player, flag: StringName, portions: int, piece_name: String, line: String
) -> void:
	if tap().take(portions) == 0:
		SpeechBubble.say_on(by, "Não sai mais nada.")
		return
	Story.state.set_flag(flag)
	_store_home_water()
	(piece(piece_name) as Interactable).enabled = false
	SpeechBubble.say_on(by, line)


# A pia e a bacia cheias viram água guardada em casa, uma vez cada; o jantar a gasta antes
# da água das mochilas. O(1).
func _store_home_water() -> void:
	var state := Story.state
	var box := state.storage(HOME_WATER)
	for flag: StringName in HOME_WATER_ITEMS:
		var stored_flag := StringName("%s_guardada" % flag)
		if not state.has_flag(flag) or state.has_flag(stored_flag):
			continue
		var item := ItemCatalog.find(HOME_WATER_ITEMS[flag] as StringName)
		if item == null:
			GameLog.error("lugar", "Item da água de casa ausente do catálogo.")
			continue
		state.set_flag(stored_flag)
		box.add(item)


# A torneira seca no meio: o que foi enchido até ali é toda a água do grupo.
func _on_dry() -> void:
	if _stage != Stage.WATER:
		return
	for piece_name: String in ["PiaDaCozinha", "Bacia"]:
		(piece(piece_name) as Interactable).enabled = false
	var lia := party.member(LIA)
	if lia != null:
		SpeechBubble.say_on(lia, "Secou. O que tá aí é o que a gente tem.", 3.0)
	Notices.post("A torneira secou. O que foi enchido é toda a água do grupo.")
	Story.reach_milestone(WATER_MILESTONE)
	_enter(Stage.KITCHEN)


# O grupo senta no chão, de costas para a barricada.
func _on_sit(_by: Player) -> void:
	if _busy:
		return
	match _stage:
		Stage.TALK:
			_busy = true
			cutscene.set_control(false)
			_light(_night_light(), 2.0)
			await talk("a_conversa")
			Story.state.set_flag(TALK_FLAG)
			cutscene.set_control(true)
			_busy = false
			_enter(Stage.NIGHT)
		Stage.NIGHT:
			if Story.state.has_flag(STAIN_FLAG):
				_spend_the_night()
			else:
				SpeechBubble.say_on(player, "Antes, lavar esse braço.")


func _enter_night() -> void:
	_light(_night_light())
	(piece("Sentar") as Interactable).enabled = true
	(piece("Sentar") as Interactable).prompt = "Sentar encostado na barricada"
	if not Story.state.has_flag(STAIN_FLAG):
		_enable("PiaDoBanheiro")
		_aim(WASH, "Lave os braços na pia do banheiro.", "PiaDoBanheiro")
		return
	_start_knocking()


# A mancha: a tela espera, como se algo fosse acontecer. Nada acontece.
func _on_wash(by: Player) -> void:
	if _busy or Story.state.has_flag(STAIN_FLAG):
		return
	_busy = true
	cutscene.set_control(false)
	for line: String in STAIN_LINES:
		SpeechBubble.say_on(by, line, 3.0)
		await cutscene.wait(3.0)
	await cutscene.wait(2.5)
	SpeechBubble.say_on(by, "...", 1.5)
	await cutscene.wait(1.5)
	SpeechBubble.say_on(by, "(Abaixa a manga.)", 2.0)
	Story.state.set_flag(STAIN_FLAG)
	(piece("PiaDoBanheiro") as Interactable).enabled = false
	cutscene.set_control(true)
	_busy = false
	cutscene.show_title("3h da manhã")
	await cutscene.wait(2.0)
	cutscene.clear_title()
	_start_knocking()


# A noite é mais clara com a lanterna do homem do carro.
func _night_light() -> Color:
	return LANTERN_LIGHT if _has_lantern() else NIGHT_LIGHT


func _has_lantern() -> bool:
	for survivor: Survivor in party.survivors():
		if survivor.backpack.count_of(&"lanterna") > 0:
			return true
	return false


# Saves de antes destas regras: a Lia recebe a queimadura da maçaneta, e a pia e a bacia
# cheias viram água guardada (só antes do jantar, que é onde ela é gasta).
func _keep_old_saves() -> void:
	var lia := party.member(LIA)
	if lia != null and _stage <= Stage.DINNER:
		LiaBurn.apply(lia.survivor, Story.state)
	if _stage <= Stage.DINNER:
		_store_home_water()


# O que muda no cenário conforme a história: a gaveta, com a lanterna no grupo.
func _set_the_scene() -> void:
	var drawer := piece("Gaveta") as PointOfInterest
	if drawer != null and _has_lantern():
		drawer.comment = DRAWER_LANTERN


func _start_knocking() -> void:
	(piece("Cama") as PointOfInterest).comment = "Não dá pra dormir com isso."
	_aim(SPEND_NIGHT, "Sente encostado na barricada para passar a noite.", "Sentar")
	_knocks.start()
	_knock()


# Três batidas, pesadas, devagar; a geladeira treme a cada uma.
func _knock() -> void:
	var door := piece("PortaDeSaida") as Node2D
	SpeechBubble.say_on(door, "TUM. TUM. TUM.", 2.0)
	camera.shake(DEBRIS_SHAKE * 0.5)
	var fridge := piece("Geladeira") as Node2D
	if fridge != null:
		var shake := create_tween()
		shake.tween_property(fridge, "rotation", 0.04, 0.06)
		shake.tween_property(fridge, "rotation", -0.04, 0.06)
		shake.tween_property(fridge, "rotation", 0.0, 0.06)


func _spend_the_night() -> void:
	_busy = true
	_knocks.stop()
	cutscene.set_control(false)
	await cutscene.fade_out(1.2)
	cutscene.show_title("Dia 1, quinta-feira, amanhecer")
	_light(DAWN_LIGHT)
	await cutscene.wait(2.6)
	cutscene.clear_title()
	Story.reach_milestone(DAWN_MILESTONE)
	_stage = Stage.MORNING
	await cutscene.fade_in(1.0)
	_busy = false
	_enter_morning(true)


# A abertura da cena 9: o alarme na rua tira os infectados da porta.
func _enter_morning(fresh: bool) -> void:
	_light(DAWN_LIGHT)
	var door := piece("PortaDeSaida") as Exit
	door.locked = false
	door.target_place = NEXT_PLACE
	door.target_entry = NEXT_ENTRY
	door.leave_comment = "Marcas de arranhão na altura do olho mágico."
	if fresh:
		cutscene.set_control(false)
		SpeechBubble.say_on(door, "(Um alarme de carro dispara na rua.)", 2.4)
		await cutscene.wait(2.0)
		SpeechBubble.say_on(door, STEPS_TEXT, 3.0)
		await cutscene.wait(3.0)
		var lia := party.member(LIA)
		if lia != null:
			SpeechBubble.say_on(lia, "O barulho chama eles. Até pra longe da gente.", 3.0)
		await cutscene.wait(2.0)
		await cutscene.fade_out(0.6)
		_place(ASIDE_SPOTS)
		await cutscene.fade_in(0.6)
		cutscene.set_control(true)
	Story.set_objective(
		Objective.new(PHARMACY, "Busque remédios na farmácia da esquina.").at(
			door.global_position / GameConfig.PX_PER_M
		)
	)


func _place(spots: Dictionary) -> void:
	for piece_name: String in spots:
		var furniture := piece(piece_name) as PushableFurniture
		if furniture != null:
			furniture.global_position = (spots[piece_name] as Vector2) * GameConfig.PX_PER_M
			furniture.moved.emit()
	refresh_paths()


func _timer(seconds: float, callback: Callable) -> Timer:
	var timer := Timer.new()
	timer.wait_time = seconds
	timer.timeout.connect(callback)
	add_child(timer)
	return timer
