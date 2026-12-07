class_name FollowCamera
extends Camera2D
## Câmera 3/4 que segue o personagem (MV11).
##
## O zoom é fixo durante o jogo. A câmera segue o alvo com suavidade, se adianta na direção
## do movimento e se aproxima um pouco nos diálogos. Ela também treme de leve quando um
## golpe acerta (CB06).

## Rapidez com que o tremor some: com 14, ele cai à metade a cada 3 quadros.
const SHAKE_DECAY: float = 14.0
## Tremor abaixo disto, em pixels, é desligado.
const SHAKE_MINIMUM: float = 0.2

## Quem a câmera segue. Pode ser qualquer nó do mundo; o adiantamento só vale para corpos
## que têm velocidade.
@export var target: Node2D
@export var base_zoom: float = 1.5
## Quanto o zoom aumenta nos diálogos.
@export var dialogue_zoom_factor: float = 1.12
## Distância, em metros, que a câmera se adianta na direção do movimento.
@export var lookahead_m: float = 1.5
## Velocidade do alvo, em m/s, em que o adiantamento chega ao máximo.
@export var full_lookahead_speed_m: float = 6.0
## Rapidez com que a câmera alcança o ponto desejado (maior = mais colada).
## Com 30, a câmera fica uns 0,15 m atrás do ponto desejado em plena corrida, o bastante
## para absorver trancos sem comer o adiantamento.
@export var follow_sharpness: float = 30.0
## Rapidez com que o adiantamento muda de direção.
@export var lookahead_sharpness: float = 4.0
@export var zoom_time: float = 0.35

var _lookahead: Vector2 = Vector2.ZERO
var _zoom_tween: Tween = null
var _shake_px: float = 0.0


func _init() -> void:
	# Move junto com a física, depois do alvo, para não tremer com a interpolação ligada.
	# Definido antes de entrar na árvore; depois disso a engine troca sozinha e avisa.
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	process_physics_priority = 100


func _ready() -> void:
	zoom = Vector2.ONE * base_zoom
	if target != null:
		global_position = target.global_position
		reset_physics_interpolation()
	make_current()


## O(1): duas interpolações de vetor por passo de física, mais o tremor.
func _physics_process(delta: float) -> void:
	_update_shake(delta)
	if target == null:
		return
	var body := target as CharacterBody2D
	var target_velocity := body.velocity if body != null else Vector2.ZERO
	var full_speed_px := GameConfig.to_px(full_lookahead_speed_m)
	var speed_ratio := minf(target_velocity.length() / full_speed_px, 1.0)
	var wanted_lookahead := (
		target_velocity.normalized() * GameConfig.to_px(lookahead_m) * speed_ratio
	)
	_lookahead = _lookahead.lerp(wanted_lookahead, _blend(lookahead_sharpness, delta))
	var wanted_position := target.global_position + _lookahead
	global_position = global_position.lerp(wanted_position, _blend(follow_sharpness, delta))


## Leva a câmera direto ao alvo, sem a transição suave: ao viajar ou carregar um save.
func snap() -> void:
	_lookahead = Vector2.ZERO
	if target != null:
		global_position = target.global_position
	reset_physics_interpolation()


## Faz a câmera tremer com a força dada, em metros. O tremor some sozinho em poucos
## quadros; um tremor mais fraco não substitui um mais forte em curso.
func shake(strength_m: float) -> void:
	_shake_px = maxf(_shake_px, GameConfig.to_px(maxf(strength_m, 0.0)))


## Aproxima a câmera ao entrar num diálogo e volta ao zoom fixo ao sair.
func set_dialogue_focus(active: bool) -> void:
	var wanted := base_zoom * dialogue_zoom_factor if active else base_zoom
	if _zoom_tween != null:
		_zoom_tween.kill()
	_zoom_tween = create_tween()
	# Diálogos pausam o jogo (RF14.3); o zoom precisa andar mesmo assim.
	_zoom_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_zoom_tween.set_trans(Tween.TRANS_SINE)
	_zoom_tween.tween_property(self, "zoom", Vector2.ONE * wanted, zoom_time)


func _update_shake(delta: float) -> void:
	if _shake_px < SHAKE_MINIMUM:
		_shake_px = 0.0
		offset = Vector2.ZERO
		return
	offset = Vector2.from_angle(randf() * TAU) * _shake_px
	_shake_px *= exp(-SHAKE_DECAY * delta)


# Fração da distância percorrida em `delta`, igual em qualquer taxa de quadros.
func _blend(sharpness: float, delta: float) -> float:
	return 1.0 - exp(-sharpness * delta)
