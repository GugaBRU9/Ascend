class_name DodgeTrail
extends Line2D
## Rastro deixado pela esquiva (MV10).
##
## Uma linha em coordenadas de mundo que acompanha o personagem durante a esquiva e some
## logo depois. É um único nó reutilizado a cada esquiva (CD07), com no máximo um ponto por
## passo de física.

const FADE_TIME: float = 0.25

var _player: Player
var _fade_left: float = 0.0


func _ready() -> void:
	top_level = true
	global_position = Vector2.ZERO
	width = GameConfig.to_px(0.5)
	default_color = Palette.PLAYER_TRAIL
	begin_cap_mode = Line2D.LINE_CAP_ROUND
	end_cap_mode = Line2D.LINE_CAP_ROUND
	set_process(false)
	set_physics_process(false)
	_player = get_parent() as Player
	if _player == null:
		GameLog.error("visual", "DodgeTrail precisa ser filho direto de um Player.")
		return
	_player.dodge_started.connect(_on_dodge_started)
	_player.dodge_ended.connect(_on_dodge_ended)


## Só roda durante a esquiva. O(1) por passo.
func _physics_process(_delta: float) -> void:
	add_point(_player.global_position)


## Só roda enquanto o rastro some. O(1) por quadro.
func _process(delta: float) -> void:
	_fade_left -= delta
	modulate.a = maxf(_fade_left / FADE_TIME, 0.0)
	if _fade_left <= 0.0:
		clear_points()
		set_process(false)


func _on_dodge_started(_direction: Vector2) -> void:
	clear_points()
	modulate.a = 1.0
	add_point(_player.global_position)
	set_process(false)
	set_physics_process(true)


func _on_dodge_ended() -> void:
	set_physics_process(false)
	_fade_left = FADE_TIME
	set_process(true)
