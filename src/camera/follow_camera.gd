class_name FollowCamera
extends Camera2D
## Câmera 3/4 que segue o personagem (MV11).
##
## O zoom é fixo durante o jogo. A câmera segue o alvo com suavidade, se adianta na direção
## do movimento e se aproxima um pouco nos diálogos.

@export var target: CharacterBody2D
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


## O(1): duas interpolações de vetor por passo de física.
func _physics_process(delta: float) -> void:
	if target == null:
		return
	var full_speed_px := GameConfig.to_px(full_lookahead_speed_m)
	var speed_ratio := minf(target.velocity.length() / full_speed_px, 1.0)
	var wanted_lookahead := (
		target.velocity.normalized() * GameConfig.to_px(lookahead_m) * speed_ratio
	)
	_lookahead = _lookahead.lerp(wanted_lookahead, _blend(lookahead_sharpness, delta))
	var wanted_position := target.global_position + _lookahead
	global_position = global_position.lerp(wanted_position, _blend(follow_sharpness, delta))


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


# Fração da distância percorrida em `delta`, igual em qualquer taxa de quadros.
func _blend(sharpness: float, delta: float) -> float:
	return 1.0 - exp(-sharpness * delta)
