class_name Companion
extends Combatant
## Corpo de um companheiro no mundo: executa o que o `CompanionBrain` decide (CP01, CP02 e
## CB08).
##
## O comportamento fica no modelo puro. Este nó informa o que ele percebe, move o corpo
## físico e avisa a aparência pelos sinais (RV02). Ele nunca faz barulho por conta própria
## (CP02) e não esbarra no protagonista nem nos outros companheiros: fica perto, mas dá
## passagem. É criado pelo `Party`.

signal hurt(damage: float)
signal went_down
signal revived
signal attack_telegraphed
## Emitido quando o golpe bate. `hits` é o número de infectados atingidos.
signal attack_struck(hit: HitInfo, hits: int)
## Emitido quando o protagonista interage com ele, de pé e fora de combate.
signal talk_requested(by: Player)

const BODY_LAYER: int = PhysicsLayers.ALLIES
const BODY_MASK: int = PhysicsLayers.WORLD
## A percepção roda a cada 6 passos de física (10 Hz), e não a cada quadro (CD09).
const PERCEPTION_INTERVAL: int = 6
## Além desta distância do protagonista, em metros, ele reaparece ao lado dele.
const WARP_DISTANCE_M: float = 18.0
## Tempo, em segundos, sem conseguir andar até ele se reagrupar, se estiver longe.
const STUCK_TIME: float = 2.0
const STUCK_DISTANCE_M: float = 3.0
## Parte do deslocamento pedido abaixo da qual o passo conta como "sem andar".
const STUCK_PROGRESS: float = 0.25
## Distância até onde dá para falar com ele ou levantá-lo, em metros. Menor que a
## distância em que ele segue o protagonista, para o aviso só aparecer quando o jogador
## vai até ele.
const TALK_REACH_M: float = 1.3
## Conversar fica abaixo dos objetos do cenário; levantar quem caiu, acima de tudo.
const TALK_PRIORITY: int = -1
const REVIVE_PRIORITY: int = 1
const TALK_PROMPT: String = "Falar"
const REVIVE_PROMPT: String = "Levantar"

var data: CompanionData
var brain: CompanionBrain
## Ficha de sobrevivência: a vida do `brain`, os ferimentos e a mochila (SB04 a SB07).
var survivor: Survivor
var party: PartyHost
## Posição dele no grupo, para as percepções não caírem todas no mesmo passo.
var index: int = 0
## Falso enquanto o roteiro quer a luta só do protagonista (o tutorial de combate): ele
## não escolhe infectado para atacar.
var fights: bool = true
## Diz se o lugar tem conversa com ele agora. Sem nada definido, sempre tem. Sem conversa
## (ou no meio de uma luta), o aviso "Falar" não aparece, para não prometer o que não há.
var talk_available: Callable = Callable()

var _senses: CompanionSenses = CompanionSenses.new()
var _enemy: Infected
var _direct_path: bool = true
var _frame: int = 0
var _stuck_time: float = 0.0
var _circle: CircleShape2D
var _interactable: Interactable
# O guia (cena 3 em diante): um ponto para onde ir no lugar do protagonista.
var _guide_m: Vector2 = Vector2.ZERO
var _guiding: bool = false


func _init() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = BODY_LAYER
	collision_mask = BODY_MASK
	_circle = CircleShape2D.new()
	var collision := CollisionShape2D.new()
	collision.shape = _circle
	add_child(collision)
	_interactable = Interactable.new()
	_interactable.prompt = TALK_PROMPT
	_interactable.reach_m = TALK_REACH_M
	_interactable.interact_priority = TALK_PRIORITY
	_interactable.interacted.connect(_on_interacted)
	add_child(_interactable)


## Define quem ele é e a que grupo pertence. Chamado pelo `Party` antes de entrar em cena.
func setup(companion_data: CompanionData, owner_party: PartyHost, party_index: int) -> void:
	data = companion_data
	party = owner_party
	index = party_index
	brain = CompanionBrain.new(data)
	survivor = Survivor.new(data.id, data.display_name, brain.health)
	survivor.injuries.changed.connect(_apply_injuries)
	_circle.radius = GameConfig.to_px(data.body_radius)
	name = data.display_name


func body_radius_m() -> float:
	return data.body_radius if data != null else super.body_radius_m()


## Caído, os infectados o ignoram (CB08).
func can_be_targeted() -> bool:
	return brain != null and not brain.is_downed()


func is_downed() -> bool:
	return brain != null and brain.is_downed()


## Aplica um golpe recebido. Devolve falso se o golpe não teve efeito.
func take_hit(hit: HitInfo) -> bool:
	if brain == null:
		return false
	var result := brain.take_hit(hit)
	if result == CompanionBrain.HitResult.IGNORED:
		return false
	hurt.emit(hit.damage)
	if hit.injury != HitInfo.NO_INJURY and survivor.injuries.add(hit.injury as Injury.Kind):
		Notices.post(Injury.notice(data.display_name, hit.injury as Injury.Kind))
	if result == CompanionBrain.HitResult.DOWNED:
		_go_down()
	return true


## Liga ou desliga a conversa com ele, conforme `talk_available` e a luta. Caído, a
## interação é a de levantar e fica sempre ligada. O(1), mais o custo de `talk_available`.
func refresh_talk() -> void:
	if brain == null or brain.is_downed():
		return
	var can := not brain.is_fighting()
	if can and talk_available.is_valid():
		can = bool(talk_available.call())
	if _interactable.enabled != can:
		_interactable.enabled = can


## Levanta o companheiro caído (CB08). Devolve falso se ele não estava caído.
func revive() -> bool:
	if brain == null or not brain.revive():
		return false
	collision_layer = BODY_LAYER
	_interactable.prompt = TALK_PROMPT
	_interactable.hold_time = 0.0
	_interactable.interact_priority = TALK_PRIORITY
	_stuck_time = 0.0
	refresh_talk()
	revived.emit()
	GameLog.info("party", "%s está de pé de novo." % data.display_name)
	return true


## Roda a 60 Hz. O(1) na maior parte dos passos; a cada 6 passos faz a percepção: uma
## busca na grade espacial dos infectados e, se estiver andando, uma consulta de caminho
## livre. A separação é O(n) no grupo, que tem no máximo 4.
func _physics_process(delta: float) -> void:
	if brain == null or party == null or not is_instance_valid(party.leader):
		return
	if brain.is_downed():
		return
	_frame += 1
	if (_frame + index * 2) % PERCEPTION_INTERVAL == 0:
		_perceive()
		refresh_talk()
	_fill_senses()
	var event := brain.tick(delta, _senses)
	_move(delta)
	match event:
		CompanionBrain.Event.WINDUP_STARTED:
			attack_telegraphed.emit()
		CompanionBrain.Event.STRIKE:
			_strike()


## Manda o companheiro ir até `point_m` e esperar lá, em vez de seguir o protagonista:
## o guia que anda na frente e mostra o caminho, ou o lugar dele num momento do roteiro.
## Enquanto guia, ele não se reagrupa ao lado do protagonista.
func guide_to(point_m: Vector2) -> void:
	_guide_m = point_m
	_guiding = true
	_stuck_time = 0.0


## Volta a seguir o protagonista.
func stop_guiding() -> void:
	_guiding = false


func is_guiding() -> bool:
	return _guiding


func guide_point() -> Vector2:
	return _guide_m


func _fill_senses() -> void:
	var leader := party.leader
	_senses.position = position_m()
	_senses.leader_position = _guide_m if _guiding else leader.position_m()
	_senses.leader_mode = leader.mode
	_senses.leader_mode_speed = MovementMode.speed(leader.mode, leader.tuning)
	# O nó de um infectado é reaproveitado; entre duas percepções ele pode ter morrido.
	var enemy_ok := is_instance_valid(_enemy) and _enemy.active and not _enemy.brain.is_dead()
	_senses.has_enemy = enemy_ok
	if enemy_ok:
		_senses.enemy_position = _enemy.position_m()


# Escolhe o infectado a atacar e confere se o caminho até o destino está livre. Ele só
# ataca quem já está atrás do grupo (ou derrubado), para nunca começar uma luta durante a
# furtividade (CP02), e não se afasta do protagonista além do limite.
func _perceive() -> void:
	_enemy = null
	var field := party.enemy_field
	if field != null and fights:
		var threat := field.nearest_threat(position_m(), data.engage_radius)
		if threat != null:
			var from_leader := threat.position_m().distance_to(party.leader.position_m())
			if from_leader <= data.leash_distance:
				_enemy = threat
	_direct_path = true
	if party.navigator != null and not brain.wish_velocity.is_zero_approx():
		_direct_path = party.navigator.path_is_clear(
			global_position,
			brain.destination * GameConfig.PX_PER_M,
			GameConfig.to_px(data.body_radius) * 0.8
		)


func _move(delta: float) -> void:
	var wish := brain.wish_velocity
	if not _direct_path and not wish.is_zero_approx() and party.navigator != null:
		# Com um obstáculo no caminho, ele segue o mesmo campo de fluxo dos infectados
		# que vão para aquele lugar (CD13).
		var direction := party.navigator.direction(position_m(), brain.destination)
		if not direction.is_zero_approx():
			wish = direction * wish.length()
	var before := global_position
	velocity = (wish + party.separation_of(index)) * GameConfig.PX_PER_M
	move_and_slide()
	_check_regroup(delta, wish, before)


# Se ele ficou longe demais, ou preso sem conseguir andar (por exemplo, atrás de uma
# mureta que o protagonista pulou), reaparece ao lado do protagonista.
func _check_regroup(delta: float, wish: Vector2, before: Vector2) -> void:
	if _guiding:
		return
	var from_leader := position_m().distance_to(party.leader.position_m())
	if wish.is_zero_approx():
		_stuck_time = 0.0
	else:
		var wanted := wish.length() * delta * GameConfig.PX_PER_M
		var moved := global_position.distance_to(before)
		_stuck_time = _stuck_time + delta if moved < wanted * STUCK_PROGRESS else 0.0
	var stuck := _stuck_time >= STUCK_TIME and from_leader > STUCK_DISTANCE_M
	if from_leader <= WARP_DISTANCE_M and not stuck:
		return
	global_position = party.regroup_point() * GameConfig.PX_PER_M
	reset_physics_interpolation()
	_stuck_time = 0.0
	_direct_path = true
	GameLog.info("party", "%s se reagrupou ao lado do protagonista." % data.display_name)


func _strike() -> void:
	var hit := brain.attack_hit(position_m())
	var hits := 0
	if party.enemy_field != null:
		hits = party.enemy_field.strike(hit)
	attack_struck.emit(hit, hits)


func _go_down() -> void:
	# No chão ele não bloqueia a passagem de ninguém.
	collision_layer = 0
	velocity = Vector2.ZERO
	_enemy = null
	_interactable.enabled = true
	_interactable.prompt = REVIVE_PROMPT
	_interactable.hold_time = data.revive_hold_time
	_interactable.interact_priority = REVIVE_PRIORITY
	went_down.emit()
	GameLog.info("party", "%s caiu e espera ajuda." % data.display_name)


# Os ferimentos valem para os companheiros também (CP06). Eles não esquivam nem carregam
# golpe: com as costas distendidas seguem o protagonista mais devagar, e com queimadura
# demoram mais para bater.
func _apply_injuries() -> void:
	var injuries := survivor.injuries
	brain.damage_scale = injuries.attack_damage_scale()
	var strained := injuries.has(Injury.Kind.STRAINED_BACK)
	brain.follow_speed_scale = Injury.COMPANION_SPEED_SCALE if strained else 1.0
	var burned := injuries.has(Injury.Kind.BURN)
	brain.windup_time_scale = Injury.COMPANION_WINDUP_SCALE if burned else 1.0


func _on_interacted(by: Player) -> void:
	if brain == null:
		return
	if brain.is_downed():
		revive()
	elif not brain.is_fighting():
		talk_requested.emit(by)
