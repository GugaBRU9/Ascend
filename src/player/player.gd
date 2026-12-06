class_name Player
extends CharacterBody2D
## Protagonista: lê a entrada e aplica as regras de movimento (MV01 a MV12).
##
## As regras ficam nos modelos puros (`MovementModel`, `DodgeModel`, `InputBuffer` e
## `AimResolver`). Este nó só traduz a entrada em chamadas e move o corpo físico. Ele não
## desenha nada: a aparência escuta os sinais abaixo (RV02).

signal dodge_started(direction: Vector2)
signal dodge_ended
## Emitido quando o personagem inverte a direção em plena corrida (poeira do MV10).
signal turned_sharply
signal traversal_started(kind: MovementTuning.Traversal, duration: float)
signal traversal_ended

enum State { NORMAL, DODGING, TRAVERSING }

## Folga, em pixels, entre o personagem e o obstáculo ao terminar uma travessia.
const TRAVERSAL_CLEARANCE: float = 2.0

@export var tuning: MovementTuning

var state: State = State.NORMAL
var mode: MovementMode.Mode = MovementMode.Mode.RUN
## Última direção de movimento pedida. A esquiva sem direção apertada vai para cá.
var facing: Vector2 = Vector2.DOWN
## Direção do ataque (MV12).
var aim_direction: Vector2 = Vector2.DOWN
## Devolve as posições, em pixels, dos alvos próximos para a assistência de mira.
## Fica vazio até a etapa 2 ligar a grade espacial de inimigos.
var aim_targets_provider: Callable = Callable()

var _movement: MovementModel
var _dodge: DodgeModel
var _buffer: InputBuffer
var _aim_assist: AimResolver.Assist
var _clock: float = 0.0
var _crouching: bool = false
var _velocity_m: Vector2 = Vector2.ZERO
var _push_time: float = 0.0
var _traversal_from: Vector2 = Vector2.ZERO
var _traversal_to: Vector2 = Vector2.ZERO
var _traversal_elapsed: float = 0.0
var _traversal_duration: float = 0.0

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
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_movement = MovementModel.new(tuning)
	_dodge = DodgeModel.new(tuning)
	_buffer = InputBuffer.new(tuning.input_buffer_window)
	_aim_assist = AimResolver.Assist.new(
		GameConfig.to_px(tuning.aim_assist_range),
		deg_to_rad(tuning.aim_assist_cone_degrees),
		deg_to_rad(tuning.aim_assist_max_correction_degrees)
	)


## Roda a 60 Hz. O(1), fora a assistência de mira no controle, que é O(n) nos alvos
## próximos entregues por `aim_targets_provider` (nenhum nesta etapa).
func _physics_process(delta: float) -> void:
	_clock += delta
	_capture_presses()
	var stick := Input.get_vector(
		InputScheme.MOVE_LEFT, InputScheme.MOVE_RIGHT, InputScheme.MOVE_UP, InputScheme.MOVE_DOWN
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


## Verdadeiro no trecho da esquiva em que o personagem não recebe dano (MV03).
func is_invulnerable() -> bool:
	return _dodge.is_invulnerable()


func dodge_charges() -> int:
	return _dodge.charges


## Velocidade atual em metros por segundo.
func speed_m() -> float:
	return GameConfig.to_m(velocity.length())


# Ações de um toque entram no buffer no quadro em que o botão é apertado (MV05).
func _capture_presses() -> void:
	if Input.is_action_just_pressed(InputScheme.DODGE):
		_buffer.press(InputScheme.DODGE, _clock)
	if Input.is_action_just_pressed(InputScheme.CROUCH):
		_crouching = not _crouching


func _update_aim(stick: Vector2) -> void:
	if not InputDevice.is_gamepad():
		aim_direction = AimResolver.from_cursor(
			global_position, get_global_mouse_position(), aim_direction
		)
		return
	var targets := PackedVector2Array()
	if aim_targets_provider.is_valid():
		targets = aim_targets_provider.call()
	aim_direction = AimResolver.from_stick(
		stick, aim_direction, global_position, targets, _aim_assist
	)


func _physics_normal(wish: Vector2, delta: float) -> void:
	if _buffer.has(InputScheme.DODGE, _clock) and _dodge.try_start(facing):
		_buffer.clear(InputScheme.DODGE)
		_push_time = 0.0
		state = State.DODGING
		dodge_started.emit(_dodge.direction)
		_physics_dodge(delta)
		return
	if _movement.is_sharp_turn(_velocity_m, wish):
		turned_sharply.emit()
	_velocity_m = _movement.step(_velocity_m, wish, MovementMode.speed(mode, tuning), delta)
	velocity = _velocity_m * GameConfig.PX_PER_M
	move_and_slide()
	# A parede pode ter cortado a velocidade; o modelo continua a partir do que sobrou.
	_velocity_m = velocity / GameConfig.PX_PER_M
	_check_traversal(wish, delta)


func _physics_dodge(delta: float) -> void:
	var step_m := _dodge.advance(delta)
	velocity = step_m / delta * GameConfig.PX_PER_M
	move_and_slide()
	if _dodge.is_active():
		return
	# Sai da esquiva já na velocidade do modo atual; o modelo freia se nada for apertado.
	_velocity_m = _dodge.direction * MovementMode.speed(mode, tuning)
	state = State.NORMAL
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
	state = State.TRAVERSING
	traversal_started.emit(obstacle.kind, _traversal_duration)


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
