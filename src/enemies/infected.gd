class_name Infected
extends CharacterBody2D
## Corpo de um infectado no mundo: executa o que o `InfectedBrain` decide.
##
## O comportamento fica no modelo puro. Este nó informa a posição e se o alvo está à
## vista, move o corpo físico e avisa a aparência pelos sinais (RV02). Os nós são criados e
## reaproveitados pelo `EnemyField` (CD07), que também põe a aparência, o
## `InfectedVisual`, como filho: `activate` põe um infectado em jogo e `deactivate` o
## guarda de volta. Do campo, ele só conhece a parte `InfectedHost`.

signal activated
signal hit_taken(result: InfectedBrain.HitResult)
signal attack_telegraphed
## Emitido no fim do bote. `landed` diz se o ataque tirou vida do alvo.
signal attack_struck(landed: bool)
signal got_up
signal died

## Ele está na camada dos infectados e esbarra no mundo, no protagonista e nos
## companheiros.
const BODY_LAYER: int = PhysicsLayers.ENEMIES
const BODY_MASK: int = PhysicsLayers.WORLD | PhysicsLayers.PLAYER | PhysicsLayers.ALLIES
## A percepção roda a cada 6 passos de física (10 Hz), e não a cada quadro (CD09).
const PERCEPTION_INTERVAL: int = 6
## Quadros de pausa ao levar um golpe (CB06).
const HIT_STOP_FRAMES: int = 3
## Tempo que o corpo fica visível depois de morrer, antes de voltar para a reserva.
const DESPAWN_TIME: float = 0.8

# Sorteio dos ferimentos, separado do sorteio do comportamento para não mudar o que cada
# infectado faz.
static var _injury_rng: RandomNumberGenerator = RandomNumberGenerator.new()

var data: InfectedData
var brain: InfectedBrain
var field: InfectedHost
## Índice deste infectado no `EnemyField` e na grade espacial.
var slot: int = -1
## Horda a que ele pertence, ou -1 se anda sozinho.
var horde_id: int = -1
var active: bool = false
## Queimadura, lentidão, atordoamento e empurrão dos fragmentos (CR01).
var ailments: InfectedAilments = InfectedAilments.new()

var _circle: CircleShape2D
## Quem ele está vendo agora: o mais próximo do grupo que está à vista.
var _target: Combatant
var _target_visible: bool = false
var _direct_path: bool = true
var _frame: int = 0
var _freeze_frames: int = 0
var _despawn_left: float = 0.0


func _init() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 0
	collision_mask = 0
	_circle = CircleShape2D.new()
	var collision := CollisionShape2D.new()
	collision.shape = _circle
	add_child(collision)
	set_physics_process(false)
	visible = false


## Põe o infectado em jogo com os dados de um tipo, em `spawn_m` (metros).
func activate(infected_data: InfectedData, spawn_m: Vector2, rng: RandomNumberGenerator) -> void:
	data = infected_data
	brain = InfectedBrain.new(data, spawn_m, rng)
	_circle.radius = GameConfig.to_px(data.body_radius)
	global_position = spawn_m * GameConfig.PX_PER_M
	velocity = Vector2.ZERO
	collision_layer = BODY_LAYER
	collision_mask = BODY_MASK
	_target = null
	_target_visible = false
	_direct_path = true
	_frame = 0
	_freeze_frames = 0
	ailments.clear()
	horde_id = -1
	active = true
	visible = true
	set_physics_process(true)
	reset_physics_interpolation()
	activated.emit()


## Tira o infectado de jogo e o deixa pronto para ser reaproveitado.
func deactivate() -> void:
	active = false
	visible = false
	collision_layer = 0
	collision_mask = 0
	set_physics_process(false)


## Posição em metros.
func position_m() -> Vector2:
	return global_position / GameConfig.PX_PER_M


## Aplica um golpe recebido. Devolve falso se o golpe não teve efeito.
func take_hit(hit: HitInfo) -> bool:
	if not active:
		return false
	var was_hunting := brain.is_hunting()
	var result := brain.take_hit(hit)
	if result == InfectedBrain.HitResult.IGNORED:
		return false
	_freeze_frames = HIT_STOP_FRAMES
	_alert_horde_if_started(was_hunting, hit.origin)
	_settle(result)
	return true


## Dano que não é golpe (queimadura, choque, salto da Energia): não derruba nem finaliza
## quem está no chão. Devolve falso se não teve efeito.
func take_damage(amount: float) -> bool:
	if not active:
		return false
	var result := brain.take_damage(amount)
	if result == InfectedBrain.HitResult.IGNORED:
		return false
	_settle(result)
	return true


## Verdadeiro enquanto ele pode receber os efeitos dos fragmentos: em jogo e vivo.
func is_affectable() -> bool:
	return active and not brain.is_dead()


# O que vem depois de um golpe ou dano: cair, morrer e avisar.
func _settle(result: InfectedBrain.HitResult) -> void:
	if result == InfectedBrain.HitResult.KNOCKED_DOWN:
		# No chão ele não bloqueia a passagem; a grade espacial ainda o acha para o golpe
		# que finaliza.
		collision_layer = 0
	elif result == InfectedBrain.HitResult.KILLED:
		collision_layer = 0
		collision_mask = 0
		_despawn_left = DESPAWN_TIME
		ailments.clear()
		field.slot_died(slot)
		died.emit()
	hit_taken.emit(result)


## Roda a 60 Hz para cada infectado ativo. O(1) na maior parte dos passos; a cada 6
## passos faz a percepção, com poucas consultas à física (o caminho livre e uma linha de
## visão por alvo ao alcance, no máximo 4), e a separação dos vizinhos é O(k) nos
## infectados das células ao redor.
func _physics_process(delta: float) -> void:
	if _freeze_frames > 0:
		_freeze_frames -= 1
		return
	if brain.is_dead():
		_despawn_left -= delta
		if _despawn_left <= 0.0:
			field.release_slot(slot)
		return
	var burned := ailments.tick(delta)
	if burned > 0.0 and take_damage(burned) and brain.is_dead():
		return
	_frame += 1
	if (_frame + slot) % PERCEPTION_INTERVAL == 0:
		_perceive()
	# Atordoado, ele fica parado e não pensa; só o empurrão ainda o move.
	if ailments.is_stunned():
		velocity = ailments.push_velocity() * GameConfig.PX_PER_M
		move_and_slide()
		return
	_move(delta)
	var was_hunting := brain.is_hunting()
	var target_m := _seen_target_m()
	var event := brain.tick(delta, position_m(), target_m, _target_visible)
	_alert_horde_if_started(was_hunting, target_m)
	match event:
		InfectedBrain.Event.WINDUP_STARTED:
			attack_telegraphed.emit()
		InfectedBrain.Event.STRIKE:
			attack_struck.emit(field.strike_targets(_attack_hit()))
		InfectedBrain.Event.GOT_UP:
			collision_layer = BODY_LAYER
			got_up.emit()


# O golpe do fim do bote. Por sorteio, ele pode deixar o ferimento do tipo (SB05).
func _attack_hit() -> HitInfo:
	var hit := brain.attack_hit(position_m())
	var chance := data.injury_chance * field.injury_scale
	if chance > 0.0 and (chance >= 1.0 or _injury_rng.randf() < chance):
		hit.injury = data.injury_kind
	return hit


func _move(delta: float) -> void:
	match brain.state:
		InfectedBrain.State.LUNGE, InfectedBrain.State.DOWNED:
			velocity = brain.advance_slide(delta) / delta * GameConfig.PX_PER_M
		InfectedBrain.State.WANDER:
			velocity = (brain.wish_velocity + field.separation_of(slot)) * GameConfig.PX_PER_M
		InfectedBrain.State.CHASE, InfectedBrain.State.INVESTIGATE:
			velocity = (_travel_velocity() + field.separation_of(slot)) * GameConfig.PX_PER_M
		_:
			velocity = Vector2.ZERO
	velocity = velocity * ailments.speed_scale() + ailments.push_velocity() * GameConfig.PX_PER_M
	move_and_slide()


# Velocidade para ir até o destino, em m/s. Com o caminho livre, vai em linha reta; senão,
# segue o campo de fluxo que o grupo inteiro divide (CD13). O(1).
func _travel_velocity() -> Vector2:
	var wish := brain.wish_velocity
	if _direct_path or wish.is_zero_approx():
		return wish
	var direction := field.steer(position_m(), brain.destination)
	if direction.is_zero_approx():
		return wish
	brain.facing = direction
	return direction * wish.length()


# Quando ele passa a saber de um alvo (viu ou levou um golpe), a horda dele vai junto.
func _alert_horde_if_started(was_hunting: bool, origin_m: Vector2) -> void:
	if horde_id >= 0 and not was_hunting and brain.is_hunting():
		field.alert_horde(horde_id, origin_m)


# Posição de quem ele está vendo, em metros. Entre duas percepções o alvo pode cair ou
# sair de cena; nesse caso ele deixa de ser visto na hora.
func _seen_target_m() -> Vector2:
	if not _target_visible:
		return Vector2.ZERO
	if not is_instance_valid(_target) or not _target.can_be_targeted():
		_target = null
		_target_visible = false
		return Vector2.ZERO
	return _target.position_m()


# Confere se o caminho até o destino está livre e escolhe quem ele vê: o mais próximo do
# grupo que está dentro do alcance dos sentidos e à vista. A consulta de raio só é feita
# para quem já está dentro do alcance e mais perto que o melhor até ali; o grupo tem no
# máximo 4.
func _perceive() -> void:
	_direct_path = true
	var travelling := (
		brain.state == InfectedBrain.State.CHASE or brain.state == InfectedBrain.State.INVESTIGATE
	)
	if travelling and not brain.wish_velocity.is_zero_approx():
		_direct_path = field.path_is_clear(global_position, data.body_radius, brain.destination)
	var own_m := position_m()
	var best: Combatant = null
	var best_distance := INF
	for candidate: Combatant in field.targets():
		if not is_instance_valid(candidate) or not candidate.can_be_targeted():
			continue
		var candidate_m := candidate.position_m()
		var distance := own_m.distance_squared_to(candidate_m)
		if distance >= best_distance or not brain.notices(own_m, candidate_m):
			continue
		if _has_line_of_sight(candidate_m):
			best = candidate
			best_distance = distance
	_target = best
	_target_visible = best != null


func _has_line_of_sight(point_m: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(
		global_position, point_m * GameConfig.PX_PER_M, PhysicsLayers.SIGHT
	)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()
