class_name Player
extends Combatant
## Protagonista: lê a entrada e aplica as regras de movimento (MV01 a MV12) e de combate
## (CB01, CB06 e CB09).
##
## As regras ficam nos modelos puros (`MovementModel`, `DodgeModel`, `AttackModel`,
## `HealthModel`, `InputBuffer` e `AimResolver`). Este nó só traduz a entrada em chamadas e
## move o corpo físico. Ele não desenha nada: a aparência escuta os sinais abaixo (RV02).

signal dodge_started(direction: Vector2)
signal dodge_ended
## Emitido quando o personagem inverte a direção em plena corrida (poeira do MV10).
signal turned_sharply
signal traversal_started(kind: MovementTuning.Traversal, duration: float)
signal traversal_ended
## Emitido quando um golpe começa. `charged` diz se é o golpe carregado.
signal attack_started(direction: Vector2, charged: bool)
## Emitido no instante em que o golpe bate. `hits` é o número de inimigos atingidos.
signal attack_struck(hit: HitInfo, hits: int, charged: bool)
signal hurt(damage: float)
signal died
## Emitido a cada barulho do protagonista (SB01): esquiva, golpes e habilidades.
signal noise_made(origin_m: Vector2, radius_m: float)
## Emitido a cada passo que faz barulho (SB01). Separado de `noise_made` porque a tela não
## abre um anel por passo: eles são mostrados por um anel fixo (`PlayerVisual`).
signal steps_made(origin_m: Vector2, radius_m: float)
signal interacted(with: Interactable)
## Emitido quando um atalho de item rápido é apertado. `used` diz se o item foi usado.
signal quick_item_pressed(slot: int, used: bool)
## Emitido quando muda a interação ao alcance; `null` quando não há nenhuma (RF14.1).
signal focus_changed(interactable: Interactable)
## Emitido quando um fragmento do engaste solta um pulso (CR01). `kind` é o tipo dele.
signal gear_pulsed(kind: int)
## Emitido quando uma habilidade é usada (RF12.4), com a direção da mira e quantos
## infectados ela atingiu.
signal ability_used(ability: AbilityData, direction: Vector2, hits: int)
## Emitido quando o jogador aperta o ataque num momento em que o jogo o tira (a luta com
## a Dona Zélia, ou sem o pé de cabra).
signal attack_refused

enum State { NORMAL, DODGING, TRAVERSING, DEAD }

## Folga, em pixels, entre o personagem e o obstáculo ao terminar uma travessia.
const TRAVERSAL_CLEARANCE: float = 2.0
## O protagonista esbarra no mundo e nos infectados; na esquiva, só no mundo.
const NORMAL_MASK: int = PhysicsLayers.WORLD | PhysicsLayers.ENEMIES
const DODGE_MASK: int = PhysicsLayers.WORLD
## Quantas áreas de interação são consideradas de uma vez ao apertar Interagir.
const INTERACT_CANDIDATES: int = 8
## A interação ao alcance é procurada a cada 6 passos de física (10 Hz).
const FOCUS_INTERVAL: int = 6
const SURVIVOR_ID: StringName = &"protagonista"
## Como o protagonista aparece nas listas do grupo.
const SURVIVOR_NAME: String = "Você"
## Distância em que um infectado atrás do grupo conta como combate, para os pulsos
## periódicos (CR01).
const COMBAT_RANGE_M: float = 12.0
## Folga, em pixels, para continuar empurrando um móvel em que ele já está encostado.
const PUSH_CONTACT_PX: float = 4.0
const LEVEL_NOTICE: String = "Nível %d: +%d pontos"
## O maior acelerado que o surto pode dar.
const MAX_SURGE_SCALE: float = 4.0

@export var tuning: MovementTuning
@export var combat: CombatTuning
@export var weapon: WeaponData
@export var noise: NoiseTuning
## Raridade da arma com que ele começa: diz os encaixes e a energia do núcleo (CR01).
@export var weapon_rarity: FragmentCore.Rarity = FragmentCore.Rarity.COMMON

## Falso nas cenas sem controle do roteiro: os botões não movem nem fazem nada, e uma
## interação de segurar em andamento é cancelada.
var controls_enabled: bool = true:
	set(value):
		controls_enabled = value
		if not value and _hold != null:
			_hold.cancel()

## Falso nos lugares de paz do prólogo (em casa, na faculdade) e enquanto ele está de mão
## vazia: o golpe e as habilidades não saem; andar, esquivar e interagir continuam.
var combat_enabled: bool = true
## Diz se ele carrega a arma (o pé de cabra). No começo do prólogo, não (`Crowbar`): a arma
## não aparece no HUD nem na mochila, e o lugar desliga o ataque.
var armed: bool = true

var state: State = State.NORMAL
var mode: MovementMode.Mode = MovementMode.Mode.RUN
## Última direção de movimento pedida. A esquiva sem direção apertada vai para cá.
var facing: Vector2 = Vector2.DOWN
## Direção do ataque (MV12).
var aim_direction: Vector2 = Vector2.DOWN
var health: HealthModel
## Ficha de sobrevivência: a mesma vida, os ferimentos e a mochila (SB04 a SB07).
var survivor: Survivor
## Os 4 atalhos de item rápido (UI09).
var quick_slots: QuickSlots = QuickSlots.new()
## Quem guarda os infectados da área. Sem ele, os golpes não acertam ninguém.
var enemy_field: EnemyField
## A interação ao alcance agora, ou `null`.
var focus: Interactable
## O engaste da arma em jogo: bônus, pulsos e reforços (CR01).
var gear: GearEffects
## Nível, experiência, pontos e habilidades equipadas (RF09 e RF12).
var evolution: EvolutionState
## O que os pontos de evolução dão agora.
var evolution_bonuses: EvolutionBonuses = EvolutionBonuses.new()
## As recargas das 2 habilidades e a Disparada em curso (CB07).
var abilities: AbilityRuntime = AbilityRuntime.new()
## O surto da cena 10: com o mundo em câmera lenta, o protagonista acelera na mesma medida.
## 1 é o normal; 2 deixa o movimento, os golpes e a recarga da esquiva duas vezes mais
## rápidos no tempo do jogo.
var surge_scale: float = 1.0:
	set(value):
		surge_scale = clampf(value, 1.0, MAX_SURGE_SCALE)
		if _attack != null:
			_apply_modifiers()

var _movement: MovementModel
var _dodge: DodgeModel
var _attack: AttackModel
var _buffer: InputBuffer
var _aim_assist: AimResolver.Assist
var _clock: float = 0.0
var _crouching: bool = false
var _velocity_m: Vector2 = Vector2.ZERO
var _push_time: float = 0.0
var _pushing: PushableFurniture
var _push_axis: Vector2 = Vector2.ZERO
var _traversal_from: Vector2 = Vector2.ZERO
var _traversal_to: Vector2 = Vector2.ZERO
var _traversal_elapsed: float = 0.0
var _traversal_duration: float = 0.0
var _freeze_frames: int = 0
var _grace_left: float = 0.0
var _step_noise_left: float = 0.0
var _hold: InteractionHold = InteractionHold.new()
var _hold_target: Interactable
var _focus_countdown: int = 0
var _interact_query: PhysicsPointQueryParameters2D
var _wielder: Wielder = Wielder.new()

@onready var _shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	if tuning == null:
		tuning = MovementTuning.new()
	var problems := tuning.validate()
	if not problems.is_empty():
		GameLog.error(
			"player",
			"Ajuste de movimento inválido (%s). Usando os valores padrão." % ", ".join(problems)
		)
		tuning = MovementTuning.new()
	combat = _valid_combat(combat)
	weapon = _valid_weapon(weapon)
	noise = _valid_noise(noise)
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_mask = NORMAL_MASK
	_movement = MovementModel.new(tuning)
	_dodge = DodgeModel.new(tuning)
	_attack = AttackModel.new(weapon)
	health = HealthModel.new(combat.max_health)
	survivor = Survivor.new(SURVIVOR_ID, SURVIVOR_NAME, health)
	survivor.injuries.changed.connect(_apply_modifiers)
	gear = GearEffects.new()
	gear.changed.connect(_apply_modifiers)
	_wielder.pulsed.connect(gear_pulsed.emit)
	_wielder.dodge_restored.connect(restore_dodge_charge)
	set_weapon_core(FragmentCore.new(weapon_rarity))
	set_evolution(EvolutionState.new())
	_buffer = InputBuffer.new(tuning.input_buffer_window)
	_aim_assist = AimResolver.Assist.new(
		tuning.aim_assist_range,
		deg_to_rad(tuning.aim_assist_cone_degrees),
		deg_to_rad(tuning.aim_assist_max_correction_degrees)
	)
	_interact_query = PhysicsPointQueryParameters2D.new()
	_interact_query.collision_mask = PhysicsLayers.INTERACTIONS
	_interact_query.collide_with_areas = true
	_interact_query.collide_with_bodies = false


## Roda a 60 Hz. O(1), fora dois pontos que dependem dos infectados próximos (k), achados
## pela grade espacial: a assistência de mira no controle e o instante em que um golpe bate.
func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	_clock += delta
	if controls_enabled:
		_capture_presses()
	# Pausa de impacto (CB06): o personagem fica parado por alguns quadros. Os apertos
	# feitos durante a pausa já foram guardados acima.
	if _freeze_frames > 0:
		_freeze_frames -= 1
		return
	_grace_left = maxf(_grace_left - delta, 0.0)
	health.tick(delta)
	_tick_gear(delta)
	abilities.tick(delta)
	var stick := Vector2.ZERO
	if controls_enabled:
		stick = Input.get_vector(
			InputScheme.MOVE_LEFT,
			InputScheme.MOVE_RIGHT,
			InputScheme.MOVE_UP,
			InputScheme.MOVE_DOWN
		)
	var wish := stick.normalized()
	if wish != Vector2.ZERO:
		facing = wish
	mode = MovementMode.resolve(
		_crouching, Input.is_action_pressed(InputScheme.WALK), stick.length(), tuning
	)
	_update_aim(stick)
	_dodge.recharge(delta)
	match state:
		State.NORMAL:
			_physics_normal(wish, delta)
		State.DODGING:
			_physics_dodge(delta)
		State.TRAVERSING:
			_physics_traversal(delta)


func is_crouching() -> bool:
	return _crouching


## Diz se ele está empurrando um móvel pesado (MV09).
func is_pushing() -> bool:
	return state == State.NORMAL and _pushing != null


## Verdadeiro no trecho da esquiva em que o personagem não recebe dano (MV03).
func is_invulnerable() -> bool:
	return _dodge.is_invulnerable()


func dodge_charges() -> int:
	return _dodge.charges


func is_dead() -> bool:
	return state == State.DEAD


func can_be_targeted() -> bool:
	return state != State.DEAD


func body_radius_m() -> float:
	return GameConfig.to_m(_body_radius())


## Quanto falta de uma interação que pede para segurar o botão, de 0 a 1 (CB08).
func interact_progress() -> float:
	return _hold.progress()


func attack_state() -> AttackModel.State:
	return _attack.state


## Índice do golpe em curso dentro do combo (0 é o primeiro).
func combo_index() -> int:
	return _attack.hit_index


## Verdadeiro enquanto o golpe em curso é o carregado.
func is_charged_strike() -> bool:
	return _attack.is_charged_strike()


## Quanto do golpe carregado está pronto, de 0 a 1.
func charge_ratio() -> float:
	return _attack.charge_ratio()


## Aplica um golpe recebido. Devolve falso se ele não tirou vida: na invulnerabilidade da
## esquiva (MV03), logo depois de outro golpe ou com o personagem já morto.
func take_hit(hit: HitInfo) -> bool:
	if state == State.DEAD or is_invulnerable() or _grace_left > 0.0:
		return false
	var scale := gear.damage_taken_scale() * evolution_bonuses.damage_taken_scale
	var applied := health.damage(hit.damage * scale)
	if applied <= 0.0:
		return false
	_grace_left = combat.hurt_grace_time
	_freeze_frames = combat.hit_stop_frames
	hurt.emit(applied)
	if hit.injury != HitInfo.NO_INJURY and survivor.injuries.add(hit.injury as Injury.Kind):
		Notices.post(Injury.notice(SURVIVOR_NAME, hit.injury as Injury.Kind))
	if health.is_dead():
		_die()
	else:
		GearApplier.apply_pulses(gear.on_hurt(), _as_wielder(), enemy_field)
	return true


## Troca o núcleo da arma, por exemplo ao carregar um jogo salvo. O engaste passa a ler o
## núcleo novo e acompanha as mudanças dele.
func set_weapon_core(core: FragmentCore) -> void:
	if core == null:
		return
	if survivor.weapon_core != null and survivor.weapon_core.changed.is_connected(_on_core_changed):
		survivor.weapon_core.changed.disconnect(_on_core_changed)
	survivor.weapon_core = core
	core.changed.connect(_on_core_changed)
	_on_core_changed()


## Troca a evolução, por exemplo ao carregar um jogo salvo, e passa a acompanhar as
## mudanças dela.
func set_evolution(state: EvolutionState) -> void:
	if state == null:
		return
	if evolution != null and evolution.changed.is_connected(_on_evolution_changed):
		evolution.changed.disconnect(_on_evolution_changed)
		evolution.leveled_up.disconnect(_on_leveled_up)
	evolution = state
	evolution.changed.connect(_on_evolution_changed)
	evolution.leveled_up.connect(_on_leveled_up)
	_on_evolution_changed()


## Soma experiência (RF09); cada nível novo vira um aviso. Devolve os níveis ganhos.
func gain_experience(amount: int) -> int:
	if state == State.DEAD:
		return 0
	return evolution.gain_xp(amount)


## Usa a habilidade do espaço `slot` (0 é Q ou LB, 1 é F ou RB). Falso se não há uma
## liberada ali, se ela está recarregando ou se o personagem está ocupado: esquivando,
## atravessando ou no meio de um golpe.
func cast_ability(slot: int) -> bool:
	var ability := AbilityCatalog.find(evolution.equipped(slot))
	if ability == null or not evolution.is_unlocked(ability) or not abilities.is_ready(slot):
		return false
	if state != State.NORMAL or _attack.is_committed():
		return false
	var power := evolution_bonuses.ability_power(ability.type())
	var hits := AbilityCaster.cast(ability, power, _as_wielder(), enemy_field)
	abilities.start_cooldown(slot, ability.cooldown * evolution_bonuses.cooldown_scale)
	_make_noise(ability.noise_radius)
	ability_used.emit(ability, aim_direction, hits)
	return true


## Devolve uma carga de esquiva na hora (o pulso de Mente). Falso se já estavam todas.
func restore_dodge_charge() -> bool:
	return _dodge.add_charge()


## Velocidade atual em metros por segundo.
func speed_m() -> float:
	return GameConfig.to_m(velocity.length())


## Usa em si mesmo o item do atalho `slot` (0 a 3), tirado da própria mochila: trata um
## ferimento ou recupera vida. Devolve falso, com o motivo num aviso, se nada foi usado.
func use_quick_item(slot: int) -> bool:
	var item := ItemCatalog.find(quick_slots.id_at(slot))
	if item == null or state == State.DEAD:
		quick_item_pressed.emit(slot, false)
		return false
	var result := ItemUse.apply(item, survivor.backpack, survivor, [survivor])
	Notices.post(ItemUse.summary(result, survivor))
	var used := result.effect != ItemUse.Effect.NONE
	quick_item_pressed.emit(slot, used)
	return used


# Ações de um toque entram no buffer no quadro em que o botão é apertado (MV05).
func _capture_presses() -> void:
	if Input.is_action_just_pressed(InputScheme.DODGE):
		_buffer.press(InputScheme.DODGE, _clock)
	if Input.is_action_just_pressed(InputScheme.ATTACK):
		if combat_enabled:
			_buffer.press(InputScheme.ATTACK, _clock)
		else:
			attack_refused.emit()
	if Input.is_action_just_pressed(InputScheme.INTERACT):
		_buffer.press(InputScheme.INTERACT, _clock)
	if Input.is_action_just_pressed(InputScheme.CROUCH):
		_crouching = not _crouching
	for slot: int in InputScheme.QUICK_ITEMS.size():
		if Input.is_action_just_pressed(InputScheme.QUICK_ITEMS[slot]):
			use_quick_item(slot)
	if not combat_enabled:
		return
	if Input.is_action_just_pressed(InputScheme.ABILITY_1):
		cast_ability(0)
	if Input.is_action_just_pressed(InputScheme.ABILITY_2):
		cast_ability(1)


func _update_aim(stick: Vector2) -> void:
	if not InputDevice.is_gamepad():
		aim_direction = AimResolver.from_cursor(
			global_position, get_global_mouse_position(), aim_direction
		)
		return
	var origin := position_m()
	var targets := PackedVector2Array()
	if enemy_field != null and not stick.is_zero_approx():
		var found: Array[Infected] = []
		enemy_field.infected_near(origin, tuning.aim_assist_range, found)
		for infected: Infected in found:
			targets.append(infected.position_m())
	aim_direction = AimResolver.from_stick(stick, aim_direction, origin, targets, _aim_assist)


func _physics_normal(wish: Vector2, delta: float) -> void:
	if _try_dodge(delta):
		return
	if _buffer.has(InputScheme.ATTACK, _clock) and _attack.try_start(aim_direction):
		_buffer.clear(InputScheme.ATTACK)
		attack_started.emit(_attack.strike_direction, false)
	if _attack.state != AttackModel.State.IDLE:
		_pushing = null
	match _attack.state:
		AttackModel.State.WINDUP:
			# A investida do golpe substitui o movimento (MV07).
			_velocity_m = _attack.advance_lunge(delta) / delta
		AttackModel.State.RECOVERY:
			_velocity_m = Vector2.ZERO
		AttackModel.State.CHARGING:
			var limit := tuning.walk_speed * combat.charging_speed_scale
			_step_movement(wish, minf(_mode_speed(), limit), delta)
		_:
			if _find_push(wish):
				_push(delta)
			else:
				_step_movement(wish, _mode_speed(), delta)
	velocity = _velocity_m * GameConfig.PX_PER_M
	move_and_slide()
	# A parede pode ter cortado a velocidade; o modelo continua a partir do que sobrou.
	_velocity_m = velocity / GameConfig.PX_PER_M
	_update_attack(delta)
	if _attack.is_committed():
		_push_time = 0.0
		_hold.cancel()
		return
	_update_step_noise(delta)
	if _attack.state == AttackModel.State.IDLE:
		_check_traversal(wish, delta)
		_update_interaction(delta)
	else:
		_push_time = 0.0
		_hold.cancel()


# A esquiva sai na hora, menos enquanto um golpe está sendo preparado: nesse caso o
# aperto fica guardado e ela cancela o fim do ataque (MV05 e MV06).
func _try_dodge(delta: float) -> bool:
	if not _buffer.has(InputScheme.DODGE, _clock):
		return false
	if _attack.state == AttackModel.State.WINDUP or not _dodge.try_start(facing):
		return false
	_buffer.clear(InputScheme.DODGE)
	_attack.cancel()
	_hold.cancel()
	_push_time = 0.0
	state = State.DODGING
	# A esquiva passa pelos infectados; as paredes continuam valendo.
	collision_mask = DODGE_MASK
	dodge_started.emit(_dodge.direction)
	_make_noise(noise.dodge_radius)
	_physics_dodge(delta)
	return true


# Acha o móvel que ele empurra: o que está encostado e na direção apertada, ao longo de um
# eixo. Continua o mesmo móvel enquanto encostado nele, mesmo num quadro em que a física
# não registrou a colisão. O(c), com c as colisões do último passo.
func _find_push(wish: Vector2) -> bool:
	if wish == Vector2.ZERO:
		_pushing = null
		return false
	var alignment := tuning.traversal_alignment
	if (
		is_instance_valid(_pushing)
		and wish.dot(_push_axis) >= alignment
		and _pushing.touches(global_position, _body_radius() + PUSH_CONTACT_PX)
	):
		return true
	_pushing = null
	for index: int in get_slide_collision_count():
		var collision := get_slide_collision(index)
		var candidate := collision.get_collider() as PushableFurniture
		if candidate == null:
			continue
		var axis := _dominant_axis(-collision.get_normal())
		if wish.dot(axis) >= alignment:
			_pushing = candidate
			_push_axis = axis
			return true
	return false


# Empurra na velocidade de empurrar (com a ajuda de quem estiver por perto): o móvel anda
# primeiro, e ele vai atrás o quanto o móvel andou.
func _push(delta: float) -> void:
	var speed := minf(_mode_speed(), _pushing.push_speed(tuning.push_speed, tuning.push_help_speed))
	var moved := _pushing.push(_push_axis * speed * delta * GameConfig.PX_PER_M)
	_velocity_m = moved / GameConfig.PX_PER_M / delta


func _step_movement(wish: Vector2, speed: float, delta: float) -> void:
	if _movement.is_sharp_turn(_velocity_m, wish):
		turned_sharply.emit()
	_velocity_m = _movement.step(_velocity_m, wish, speed, delta)


func _update_attack(delta: float) -> void:
	var was_charging := _attack.is_charging()
	var held := controls_enabled and combat_enabled and Input.is_action_pressed(InputScheme.ATTACK)
	var strike := _attack.tick(delta, held, aim_direction)
	if strike != AttackModel.Strike.NONE:
		_resolve_strike(strike == AttackModel.Strike.CHARGED)
	elif was_charging and _attack.state == AttackModel.State.WINDUP:
		attack_started.emit(_attack.strike_direction, true)


# O instante em que o golpe bate: confere quem está no arco e aplica o dano. O(k), com k
# os infectados perto do personagem, achados pela grade espacial (CD05).
func _resolve_strike(charged: bool) -> void:
	_velocity_m = Vector2.ZERO
	velocity = Vector2.ZERO
	var hit := HitInfo.new()
	hit.origin = position_m()
	hit.direction = _attack.strike_direction
	hit.reach = weapon.reach + gear.reach_bonus() + evolution_bonuses.reach_bonus
	hit.arc = deg_to_rad(weapon.arc_degrees)
	hit.damage = _attack.strike_damage
	hit.knocks_down = charged
	hit.knockback = _attack.strike_knockback
	var hits := 0
	var struck: Array[Infected] = []
	if enemy_field != null:
		hits = enemy_field.strike(hit, struck)
	if hits > 0:
		_freeze_frames = combat.hit_stop_frames
		GearApplier.on_strike(_as_wielder(), hit, struck, charged, enemy_field)
	attack_struck.emit(hit, hits, charged)
	_make_noise(weapon.noise_radius)


# Passos: um barulho a cada intervalo enquanto o personagem se move, com o raio do modo
# de movimento (MV02). Agachado, o raio é zero e nada é avisado. O(1).
func _update_step_noise(delta: float) -> void:
	if _velocity_m.length() < noise.step_min_speed:
		_step_noise_left = 0.0
		return
	_step_noise_left -= delta
	if _step_noise_left > 0.0:
		return
	_step_noise_left = noise.step_interval
	var radius := noise.movement_radius(mode)
	if radius > 0.0:
		steps_made.emit(position_m(), radius)


# Interação com o cenário (RF14.1): acha o que está ao alcance, a 10 Hz e no passo de um
# aperto; um toque aciona na hora, e as interações que pedem para segurar contam o tempo
# enquanto o botão fica apertado e o alvo continua ao alcance (CB08). O(c), com c limitado
# a 8, só nos passos em que a consulta é feita.
func _update_interaction(delta: float) -> void:
	var pressed := _buffer.has(InputScheme.INTERACT, _clock)
	_focus_countdown -= 1
	if _focus_countdown <= 0 or pressed:
		_focus_countdown = FOCUS_INTERVAL
		_set_focus(_find_interactable())
	if _hold.is_active():
		var still_valid := (
			controls_enabled
			and Input.is_action_pressed(InputScheme.INTERACT)
			and is_instance_valid(_hold_target)
			and _hold_target.contains(global_position)
		)
		if _hold.tick(delta, still_valid) == InteractionHold.Result.DONE:
			_interact_with(_hold_target)
		return
	if not pressed:
		return
	_buffer.clear(InputScheme.INTERACT)
	if focus == null:
		return
	if focus.hold_time <= 0.0:
		_interact_with(focus)
		return
	_hold_target = focus
	_hold.begin(focus.hold_time)


func _interact_with(target: Interactable) -> void:
	target.interact(self)
	interacted.emit(target)


func _set_focus(candidate: Interactable) -> void:
	if candidate == focus:
		return
	focus = candidate
	focus_changed.emit(focus)


# Entre as áreas de interação que contêm o centro do personagem, a de maior prioridade e,
# no empate, a mais próxima. Uma consulta de ponto à física.
func _find_interactable() -> Interactable:
	_interact_query.position = global_position
	var found := get_world_2d().direct_space_state.intersect_point(
		_interact_query, INTERACT_CANDIDATES
	)
	var best: Interactable = null
	var best_distance := INF
	for entry: Dictionary in found:
		var candidate := entry["collider"] as Interactable
		if candidate == null or not candidate.enabled:
			continue
		var distance := candidate.global_position.distance_squared_to(global_position)
		var better := (
			best == null
			or candidate.interact_priority > best.interact_priority
			or (candidate.interact_priority == best.interact_priority and distance < best_distance)
		)
		if better:
			best = candidate
			best_distance = distance
	return best


func _make_noise(radius_m: float) -> void:
	if radius_m > 0.0:
		noise_made.emit(position_m(), radius_m)


func _physics_dodge(delta: float) -> void:
	var step_m := _dodge.advance(delta)
	velocity = step_m / delta * GameConfig.PX_PER_M
	move_and_slide()
	if _dodge.is_active():
		return
	# Sai da esquiva já na velocidade do modo atual; o modelo freia se nada for apertado.
	_velocity_m = _dodge.direction * MovementMode.speed(mode, tuning)
	state = State.NORMAL
	collision_mask = NORMAL_MASK
	dodge_ended.emit()


func _physics_traversal(delta: float) -> void:
	_traversal_elapsed += delta
	var progress := minf(_traversal_elapsed / _traversal_duration, 1.0)
	global_position = _traversal_from.lerp(_traversal_to, progress)
	velocity = (_traversal_to - _traversal_from) / _traversal_duration
	if progress < 1.0:
		return
	var direction := (_traversal_to - _traversal_from).normalized()
	_velocity_m = direction * MovementMode.speed(mode, tuning)
	state = State.NORMAL
	traversal_ended.emit()


# Atravessa o obstáculo quando o jogador segura a direção contra ele pelo tempo do tipo
# (MV08). O(c), com c o número de colisões do último passo (no máximo 4 na engine).
func _check_traversal(wish: Vector2, delta: float) -> void:
	var obstacle: TraversalObstacle = null
	var axis := Vector2.ZERO
	if wish != Vector2.ZERO:
		for index: int in get_slide_collision_count():
			var collision := get_slide_collision(index)
			var candidate := collision.get_collider() as TraversalObstacle
			if candidate == null:
				continue
			var into_obstacle := _dominant_axis(-collision.get_normal())
			if wish.dot(into_obstacle) >= tuning.traversal_alignment:
				obstacle = candidate
				axis = into_obstacle
				break
	if obstacle == null or not obstacle.allows(mode):
		_push_time = 0.0
		return
	_push_time += delta
	if _push_time < tuning.traversal_hold_time(obstacle.kind):
		return
	_push_time = 0.0
	var exit_distance := obstacle.depth_along(axis) + 2.0 * _body_radius() + TRAVERSAL_CLEARANCE
	var exit_point := global_position + axis * exit_distance
	if not _is_spot_free(exit_point):
		return
	_traversal_from = global_position
	_traversal_to = exit_point
	_traversal_elapsed = 0.0
	_traversal_duration = tuning.traversal_duration(obstacle.kind)
	_attack.interrupt()
	_hold.cancel()
	state = State.TRAVERSING
	traversal_started.emit(obstacle.kind, _traversal_duration)


# Os ferimentos valem até serem tratados (SB05): costas distendidas atrasam a recarga
# da esquiva, corte enfraquece o ataque e queimadura atrasa o golpe carregado. O
# arranhão, que diminui a vida máxima, é aplicado pela própria ficha.
# Os ferimentos (SB05) e o engaste (CR01) mudam as mesmas escalas: elas se multiplicam.
func _apply_modifiers() -> void:
	var evo := evolution_bonuses
	var surge := 1.0 / surge_scale
	_dodge.recharge_time_scale = (
		survivor.injuries.dodge_recharge_scale()
		* gear.dodge_recharge_scale()
		* evo.dodge_recharge_scale
		* surge
	)
	_attack.damage_scale = (
		survivor.injuries.attack_damage_scale() * gear.damage_scale() * evo.damage_scale
	)
	_attack.charge_time_scale = survivor.injuries.charge_time_scale() * surge
	_attack.recovery_time_scale = gear.recovery_time_scale() * evo.recovery_time_scale * surge


func _on_evolution_changed() -> void:
	evolution_bonuses = EvolutionBonuses.from_state(evolution)
	health.bonus_max_health = evolution_bonuses.bonus_max_health
	_apply_modifiers()


func _on_leveled_up(level: int) -> void:
	Notices.post(LEVEL_NOTICE % [level, evolution.tuning.points_per_level])
	GameLog.info("player", "Nível %d." % level)


func _on_core_changed() -> void:
	gear.set_core(survivor.weapon_core)


# Os tempos do engaste e os pulsos periódicos, que só disparam com um infectado atrás do
# grupo por perto. O(1), mais a busca na grade quando um pulso periódico está pronto.
func _tick_gear(delta: float) -> void:
	var in_combat := (
		gear.periodic_due(delta)
		and enemy_field != null
		and enemy_field.nearest_threat(position_m(), COMBAT_RANGE_M) != null
	)
	GearApplier.apply_pulses(gear.tick(delta, in_combat), _as_wielder(), enemy_field)


# O protagonista como o engaste e as habilidades o veem, com a posição e a mira de agora.
func _as_wielder() -> Wielder:
	return _wielder.refresh(gear, health, abilities, position_m(), aim_direction)


func _mode_speed() -> float:
	return (
		MovementMode.speed(mode, tuning)
		* gear.move_scale()
		* evolution_bonuses.move_scale
		* abilities.move_scale()
		* surge_scale
	)


func _die() -> void:
	state = State.DEAD
	_attack.interrupt()
	_hold.cancel()
	_set_focus(null)
	_velocity_m = Vector2.ZERO
	velocity = Vector2.ZERO
	died.emit()
	GameLog.info("player", "O protagonista morreu.")


func _valid_combat(candidate: CombatTuning) -> CombatTuning:
	if candidate == null:
		return CombatTuning.new()
	var problems := candidate.validate()
	if problems.is_empty():
		return candidate
	GameLog.error(
		"player", "Ajuste de combate inválido (%s). Usando os valores padrão." % ", ".join(problems)
	)
	return CombatTuning.new()


func _valid_noise(candidate: NoiseTuning) -> NoiseTuning:
	if candidate == null:
		return NoiseTuning.new()
	var problems := candidate.validate()
	if problems.is_empty():
		return candidate
	GameLog.error(
		"player", "Ajuste de barulho inválido (%s). Usando os valores padrão." % ", ".join(problems)
	)
	return NoiseTuning.new()


func _valid_weapon(candidate: WeaponData) -> WeaponData:
	if candidate == null:
		return WeaponData.new()
	var problems := candidate.validate()
	if problems.is_empty():
		return candidate
	GameLog.error("player", "Arma inválida (%s). Usando a arma padrão." % ", ".join(problems))
	return WeaponData.new()


# Aproxima uma direção para o eixo horizontal ou vertical mais próximo.
func _dominant_axis(direction: Vector2) -> Vector2:
	if absf(direction.x) >= absf(direction.y):
		return Vector2(signf(direction.x), 0.0)
	return Vector2(0.0, signf(direction.y))


func _body_radius() -> float:
	var circle := _shape.shape as CircleShape2D
	if circle == null:
		return GameConfig.to_px(0.35)
	return circle.radius


# Uma consulta de forma à engine de física; ela usa a própria partição espacial (CD05).
func _is_spot_free(point: Vector2) -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _shape.shape
	query.transform = Transform2D(0.0, point)
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()
