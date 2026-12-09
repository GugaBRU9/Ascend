extends GameLevel
## Cena 10, partes 5 e 6: o surto e a escada.
##
## No corredor, entre o grupo e a escada para o terraço, está a Dona Zélia. Ela agarra o
## antebraço esquerdo do protagonista, bem em cima da mancha. Um calor sobe do braço até o
## peito, e tudo fica devagar: a tela entra em câmera lenta, e o protagonista se move mais
## rápido do que nunca. Desta vez o ataque funciona. Depois, ele segura a escada contra a
## horda enquanto o Caio e a Lia sobem, até a Lia chamar lá de cima: "Vem!"
##
## O surto é um evento do roteiro, não uma habilidade: dura só até o fim desta cena, e o
## jogo não explica nada.

const FIGHT: StringName = &"nao_hesitar"
const HOLD: StringName = &"segurar_a_escada"
const GO_UP: StringName = &"subir"
const SURGE_FLAG: StringName = &"surto"
const ZELIA_MILESTONE: StringName = &"marco_surto"
const STAIRS_FLAG: StringName = &"escada_segura"
const CAIO: StringName = &"caio"
const LIA: StringName = &"lia"
const ZELIA_PATH: String = "res://data/enemies/dona_zelia.tres"
## De onde a horda sobe: a escada principal, no fim do corredor.
const STAIRS_TOP := Vector2(18.6, 3.0)
const ROOF_DOOR := Vector2(12.6, 1.2)
## Quanto tempo o protagonista segura a escada, em segundos de relógio (fora da câmera
## lenta), e o ritmo da horda.
const HOLD_SECONDS: float = 22.0
const HORDE_INTERVAL: float = 1.1
const HORDE_MAX_ALIVE: int = 9
const GRAB_LINE: String = "(Ela agarra o antebraço esquerdo. Bem em cima da mancha.)"
const HEAT_LINE: String = "(Um calor sobe do braço até o peito. Tudo fica devagar.)"

var surge: Surge
var _zelia: Infected
var _started: bool = false
var _hold_timer: Timer
var _horde_timer: Timer
var _climbers: Array[Companion] = []


func _setup() -> void:
	surge = Surge.new()
	add_child(surge)
	(piece("PertoDaZelia") as TriggerZone).entered.connect(_on_near_zelia)
	enemies.enemy_died.connect(_on_infected_died)
	_hold_timer = _clock_timer(HOLD_SECONDS, _on_held, true)
	_horde_timer = _clock_timer(HORDE_INTERVAL, _on_horde_tick, false)


func _start() -> void:
	var state := Story.state
	if state.has_flag(STAIRS_FLAG):
		remove_piece(piece("Zelia"))
		_point_up()
		return
	if state.has_flag(ZELIA_MILESTONE):
		remove_piece(piece("Zelia"))
		surge.start(player)
		_hold_the_stairs()
		return
	player.combat_enabled = false
	var door := piece("EscadaDoTerraco") as Node2D
	Story.set_objective(
		Objective.new(GO_UP, "A escada do terraço.").at(door.global_position / GameConfig.PX_PER_M)
	)


## A Dona Zélia infectada, enquanto está viva.
func zelia() -> Infected:
	return _zelia


## Diz se o grupo ainda está segurando a escada.
func holding() -> bool:
	return not _hold_timer.is_stopped()


func _on_near_zelia(_by: Player) -> void:
	if _started or Story.state.has_flag(ZELIA_MILESTONE):
		return
	_started = true
	cutscene.set_control(false)
	var npc := piece("Zelia") as Npc
	await npc.walk_to(player.position_m() + Vector2(0.8, 0.0), 3.0)
	SpeechBubble.say_on(player, GRAB_LINE, 2.6)
	camera.shake(DEBRIS_SHAKE)
	await cutscene.wait(2.4)
	Story.state.set_flag(SURGE_FLAG)
	SpeechBubble.say_on(player, HEAT_LINE, 2.6)
	surge.start(player)
	await cutscene.wait(1.0)
	_zelia = turn_infected(npc, _load_infected(ZELIA_PATH))
	player.combat_enabled = can_fight()
	SpeechBubble.say_on(player, "Dessa vez eu não hesito.", 2.4)
	cutscene.set_control(true)
	Story.set_objective(Objective.new(FIGHT, "Dessa vez, não hesite."))


func _on_infected_died(infected: Infected) -> void:
	if infected != _zelia or _zelia == null:
		return
	_zelia = null
	Story.reach_milestone(ZELIA_MILESTONE)
	_hold_the_stairs()


# "Vai! Sobe!" O protagonista segura a escada enquanto o Caio e a Lia sobem.
func _hold_the_stairs() -> void:
	player.combat_enabled = can_fight()
	SpeechBubble.say_on(player, "Vai! Sobe!", 2.0)
	_climbers.clear()
	for member_id: StringName in [CAIO, LIA]:
		var member := party.member(member_id)
		if member != null:
			member.fights = false
			member.guide_to(ROOF_DOOR)
			_climbers.append(member)
	var stairs := piece("EscadaDoTerraco") as Node2D
	Story.set_objective(
		Objective.new(HOLD, "Segure o corredor enquanto o Caio e a Lia sobem.").at(
			stairs.global_position / GameConfig.PX_PER_M
		)
	)
	_hold_timer.start()
	_horde_timer.start()
	_on_horde_tick()


func _on_horde_tick() -> void:
	if enemies.alive_count() >= HORDE_MAX_ALIVE:
		return
	enemies.spawn(common_infected, STAIRS_TOP + Vector2(0.0, randf_range(-1.2, 1.2)))


# A Lia chama lá de cima.
func _on_held() -> void:
	_horde_timer.stop()
	Story.state.set_flag(STAIRS_FLAG)
	var lia := party.member(LIA)
	SpeechBubble.say_on(lia if lia != null else player, "Vem!", 2.0)
	for member: Companion in _climbers:
		if is_instance_valid(member):
			member.fights = true
	_point_up()


func _point_up() -> void:
	var stairs := piece("EscadaDoTerraco") as Node2D
	Story.set_objective(
		Objective.new(GO_UP, "Suba!").at(stairs.global_position / GameConfig.PX_PER_M)
	)


# Um relógio que corre no tempo real, fora da câmera lenta do surto.
func _clock_timer(seconds: float, callback: Callable, once: bool) -> Timer:
	var timer := Timer.new()
	timer.wait_time = seconds
	timer.one_shot = once
	timer.ignore_time_scale = true
	timer.timeout.connect(callback)
	add_child(timer)
	return timer
