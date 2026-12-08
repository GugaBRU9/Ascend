extends GameLevel
## Cena 3, parte 1: a chegada ao instituto, às 9h40. Na porta, o Caio espera com dois cafés:
## a conversa tem escolha e, no fim dela, ele entra no grupo e passa a guiar até a sala de
## prova, no segundo andar. Se o protagonista se afastar do caminho, ele chama.

const TITLE: String = "Dia 0, 9h40"
const TITLE_SECONDS: float = 1.6
const FADE: float = 0.8
const REACH_THE_ROOM: StringName = &"chegar_a_sala"
const ARRIVED_MILESTONE: StringName = &"marco_chegou_ao_instituto"
const CAIO_MILESTONE: StringName = &"marco_caio_no_grupo"
## O marco posto pelo diálogo da porta; também libera a escada.
const TALKED_FLAG: StringName = &"caio_cafe"
const CAIO: StringName = &"caio"
const WANDER_LINE: String = "A sala é pro outro lado, cara."
## Onde o Caio espera, ao pé da escada, em metros.
const GUIDE_SPOT := Vector2(24.0, 6.0)

var _guide_call: GuideCall


## O Caio da porta, enquanto ele ainda não entrou no grupo (o companheiro também se chama
## Caio, então a busca é pelo caminho, e não pelo nome).
func door_caio() -> Npc:
	return get_node_or_null(^"Pontos/Caio") as Npc


func _setup() -> void:
	dialogue_finished.connect(_on_dialogue_finished)


func _start() -> void:
	if Story.state.has_flag(TALKED_FLAG):
		_remove_door_caio()
		_start_guiding()
	if Story.state.has_flag(ARRIVED_MILESTONE):
		return
	var target := player.position_m()
	if door_caio() != null:
		target = door_caio().position_m()
	# A escada só libera depois de falar com o Caio: o objetivo diz isso, e não só o destino.
	Story.set_objective(
		Objective.new(REACH_THE_ROOM, "Fale com o Caio, na porta do instituto.").at(target)
	)
	Story.reach_milestone(ARRIVED_MILESTONE)
	_play_opening()


## O aviso de quem se afasta do caminho, enquanto o Caio guia.
func guide_call() -> GuideCall:
	return _guide_call


func _play_opening() -> void:
	cutscene.set_control(false)
	cutscene.cover()
	cutscene.show_title(TITLE)
	await cutscene.wait(TITLE_SECONDS)
	cutscene.clear_title()
	await cutscene.fade_in(FADE)
	cutscene.set_control(true)


# O Caio da porta é uma pessoa do cenário; depois da conversa, vira o companheiro, no
# mesmo lugar.
func _on_dialogue_finished(dialogue_id: StringName) -> void:
	if dialogue_id != &"caio_cafe" or not Story.state.has_flag(TALKED_FLAG):
		return
	if party.member(CAIO) != null:
		return
	var at := door_caio().global_position if door_caio() != null else player.global_position
	_remove_door_caio()
	var caio := join_party(CAIO)
	if caio == null:
		return
	caio.global_position = at
	caio.reset_physics_interpolation()
	var stairs := piece("SubirEscada") as Node2D
	Story.set_objective(
		Objective.new(REACH_THE_ROOM, "Siga o Caio até a sala de prova.").at(
			stairs.global_position / GameConfig.PX_PER_M
		)
	)
	Story.reach_milestone(CAIO_MILESTONE)
	_start_guiding()


func _remove_door_caio() -> void:
	remove_piece(door_caio())


func _start_guiding() -> void:
	var caio := party.member(CAIO)
	if caio == null or _guide_call != null:
		return
	caio.guide_to(GUIDE_SPOT)
	_guide_call = GuideCall.new(caio, player, WANDER_LINE)
	add_child(_guide_call)
