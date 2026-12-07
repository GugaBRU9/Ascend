class_name SaveDirector
extends Node
## O salvamento dentro da cena do jogo (RF10, RF11 e SB11 a SB12): monta o save a partir do
## protagonista, do grupo e da história; aplica um save carregado; salva nos pontos de
## descanso e, sozinho, nos marcos da história; leva o grupo de um ponto de descanso a
## outro; e cuida da morte do protagonista.
##
## Quem grava no disco é a `Session`. A troca de cena fica com a cena do jogo, que escuta
## `restart_requested` e `main_menu_requested`.

## Pedido de recarregar a cena do jogo (o save pendente já está na `Session`).
signal restart_requested
signal main_menu_requested

const SAVED_NOTICE: String = "Jogo salvo"
const DISCOVERED_NOTICE: String = "Ponto de descanso descoberto: %s"
## Tempo entre a morte e a tela da morte, para o golpe final ser visto.
const DEATH_DELAY: float = 1.2
## Um companheiro que estava caído ao salvar volta de pé com esta parte da vida.
const COMPANION_MIN_HEALTH_RATIO: float = 0.25
## Onde os companheiros ficam, em metros, em volta do protagonista ao chegar.
const COMPANION_OFFSETS: Array[Vector2] = [Vector2(-0.9, 0.5), Vector2(0.9, 0.5)]

var player: Player
var party: Party
var camera: FollowCamera
## A área andável, em metros: uma posição salva fora dela é trazida para dentro.
var area_m: Rect2 = Rect2(Vector2.ZERO, Vector2(40.0, 24.0))
## O nome do lugar, para a lista de espaços.
var place_name: String = ""
## O lugar (`Places`) desta cena, gravado no save.
var level_id: StringName = Places.START

var _points: Dictionary = {}
var _entries: Dictionary = {}
var _discovered: Array[StringName] = []
var _death: DeathScreen
var _outcome: String = ""


func _init() -> void:
	_death = DeathScreen.new()
	_death.confirmed.connect(_on_death_confirmed)
	add_child(_death)


func _process(delta: float) -> void:
	if player != null and not player.is_dead():
		Session.playtime += delta


## Registra um ponto de descanso da cena.
func add_rest_point(point: RestPoint) -> void:
	_points[point.point_id] = point


## Registra uma entrada da cena, onde o grupo aparece ao chegar de outro lugar.
func add_entry(entry: EntryPoint) -> void:
	_entries[entry.entry_id] = entry


## O jogo de agora, pronto para levar o grupo à entrada `entry` do lugar `place`.
func capture_for_travel(place: StringName, entry: StringName) -> SaveGame:
	var game := capture(null)
	game.level_id = place
	game.entry = entry
	return game


## Liga o salvamento à cena, depois de ela estar montada: aplica o save pendente da
## `Session` ou, numa partida nova, salva o começo.
func begin() -> void:
	player.died.connect(_on_player_died)
	Story.milestone_reached.connect(_on_milestone_reached)
	var pending := Session.take_pending()
	if pending != null:
		apply(pending)
	elif Session.has_slot():
		autosave()


func death_screen() -> DeathScreen:
	return _death


func is_discovered(point_id: StringName) -> bool:
	return _discovered.has(point_id)


## Marca o ponto como descoberto, com aviso. Falso se já era.
func discover(point: RestPoint) -> bool:
	if point == null or _discovered.has(point.point_id):
		return false
	_discovered.append(point.point_id)
	Notices.post(DISCOVERED_NOTICE % point.display_name)
	return true


## Os pontos descobertos para onde dá para viajar a partir de `from`, na ordem da descoberta.
func destinations(from: RestPoint) -> Array[RestPoint]:
	var result: Array[RestPoint] = []
	for point_id: StringName in _discovered:
		var point := _points.get(point_id) as RestPoint
		if point != null and point != from:
			result.append(point)
	return result


## Salva no ponto de descanso `point` (RF11.1). Devolve o texto para a tela.
func save_at(point: RestPoint) -> String:
	var failure := Session.write(capture(point))
	return "Jogo salvo no espaço %d." % (Session.slot + 1) if failure.is_empty() else failure


## Salva sozinho, fora de um ponto de descanso (RF11.2). Falso se não salvou.
func autosave() -> bool:
	if player == null or player.is_dead() or not Session.has_slot():
		return false
	if not Session.write(capture(null)).is_empty():
		return false
	Notices.post(SAVED_NOTICE)
	return true


## Leva o grupo de `from` até `to`, gastando água e comida como um descanso (SB12).
func travel(from: RestPoint, to: RestPoint) -> Trip:
	var trip := Trip.new()
	if to == null or to == from or not _discovered.has(to.point_id):
		trip.text = "Esse lugar ainda não foi descoberto."
		return trip
	var result := RestRule.rest(party.survivors())
	if not result.supplied:
		trip.text = "Para viajar falta %s." % RestRule.missing_text(result)
		return trip
	_place_group(to.arrival_m())
	trip.moved = true
	var cost := "-%d água, -%d comida" % [result.water_used, result.food_used]
	trip.text = "Viagem até %s: %s." % [to.display_name, cost]
	return trip


## O estado de agora como um save. `point` é o ponto de descanso onde se salva, ou `null`.
func capture(point: RestPoint) -> SaveGame:
	var game := SaveGame.new()
	var place := PackedStringArray()
	if not place_name.is_empty():
		place.append(place_name)
	if point != null:
		game.rest_point = point.point_id
		place.append(point.display_name)
	game.place = ", ".join(place)
	game.level_id = level_id
	game.position_m = player.position_m()
	game.discovered = _discovered.duplicate()
	game.story = Story.state.to_dict()
	game.objective = Objective.to_dict(Story.objective)
	game.evolution = player.evolution.to_dict()
	game.quick_slots = player.quick_slots.to_list()
	for survivor: Survivor in party.survivors():
		game.members.append(survivor.to_dict())
	return game


## Aplica um save carregado à cena. Devolve os problemas achados (também vão para o log).
func apply(game: SaveGame) -> PackedStringArray:
	var problems := PackedStringArray()
	Story.restore(
		StoryState.from_dict(game.story, problems), Objective.from_dict(game.objective, problems)
	)
	# Os pontos de outros lugares também ficam: valem para viajar até lá.
	_discovered = game.discovered.duplicate()
	player.set_evolution(EvolutionState.from_dict(game.evolution, problems))
	player.quick_slots.restore(game.quick_slots, problems)
	for record: Dictionary in game.members:
		_restore_member(record, problems)
	var entry := _entries.get(game.entry) as EntryPoint
	var point := _points.get(game.rest_point) as RestPoint
	if entry != null:
		_place_group(entry.position_m())
	elif point != null:
		_place_group(point.arrival_m())
	else:
		var inside := area_m.grow(-1.0)
		_place_group(game.position_m.clamp(inside.position, inside.end))
	if not problems.is_empty():
		GameLog.warning("save", "Save carregado com correções: %s." % "; ".join(problems))
	return problems


func _restore_member(record: Dictionary, problems: PackedStringArray) -> void:
	var id := StringName(record.get("id", "") as String)
	if id == player.survivor.id:
		player.survivor.restore(record, problems, 1.0)
		player.set_weapon_core(Survivor.core_from(record, problems))
		return
	var companion := party.member(id)
	if companion == null:
		problems.append("pessoa desconhecida no grupo: '%s'" % id)
		return
	var survivor := companion.survivor
	var floor_health := survivor.health.max_health() * COMPANION_MIN_HEALTH_RATIO
	survivor.restore(record, problems, floor_health)
	survivor.weapon_core = Survivor.core_from(record, problems)


# Põe o protagonista em `at_m` e os companheiros em volta, e leva a câmera junto.
func _place_group(at_m: Vector2) -> void:
	player.global_position = at_m * GameConfig.PX_PER_M
	player.velocity = Vector2.ZERO
	player.reset_physics_interpolation()
	if party != null:
		var index := 0
		for companion: Companion in party.members():
			var offset := COMPANION_OFFSETS[index % COMPANION_OFFSETS.size()]
			companion.global_position = (at_m + offset) * GameConfig.PX_PER_M
			companion.velocity = Vector2.ZERO
			companion.reset_physics_interpolation()
			index += 1
	if camera != null:
		camera.snap()


func _on_milestone_reached(_milestone: StringName) -> void:
	autosave()


# RF10 e CB09: a morte leva ao último salvamento; no permadeath, apaga o save na hora,
# antes da tela, para fechar o jogo não escapar dela.
func _on_player_died() -> void:
	if Session.permadeath and Session.has_slot():
		Session.end_permadeath_run()
		_outcome = DeathScreen.PERMADEATH
	elif Session.has_slot() and Session.store.has(Session.slot):
		_outcome = DeathScreen.BACK_TO_SAVE
	else:
		_outcome = DeathScreen.NO_SAVE
	await get_tree().create_timer(DEATH_DELAY, false).timeout
	if is_inside_tree():
		_death.show_outcome(_outcome)


func _on_death_confirmed() -> void:
	if _outcome == DeathScreen.PERMADEATH:
		main_menu_requested.emit()
		return
	if _outcome == DeathScreen.BACK_TO_SAVE:
		var problems := PackedStringArray()
		if not Session.load_slot(Session.slot, problems):
			GameLog.error("save", "O último save não abriu: %s." % "; ".join(problems))
	restart_requested.emit()
