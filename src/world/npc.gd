@tool
class_name Npc
extends Node2D
## Uma pessoa (ou um bicho) do cenário que não luta nem segue o grupo: a Dona Zélia, o
## professor, a senhora do ponto (RF13). Interagir abre o diálogo dela; sem diálogo, o
## protagonista (ou ela mesma, com `speaks_comment`) diz `comment` numa conversa, que a
## cena abre (`remarked`).
##
## A aparência é provisória (RV01): um círculo com a inicial. Ela não fala sozinha: toda
## fala é uma conversa que para o jogo, aberta pelo roteiro do lugar.

signal talked(by: Player)
## Pedido de conversa com o comentário de quem interagiu; quem atende é o `GameLevel`.
signal remarked(lines: Array[DialogueLine])

const RADIUS_M: float = 0.38
## Velocidade de quem anda pelo roteiro, em m/s.
const WALK_SPEED_M: float = 2.6
const FONT_SIZE: int = 13

@export var npc_id: StringName = &""
@export var display_name: String = "":
	set(value):
		display_name = value
		queue_redraw()
@export var color: Color = Color("b48ead"):
	set(value):
		color = value
		queue_redraw()
## O diálogo de `data/dialogues` que abre ao falar (sem a extensão). Vazio: só o comentário.
@export var dialogue: String = ""
@export_multiline var comment: String = ""
## Ligado, quem diz `comment` é a própria pessoa, e não o protagonista.
@export var speaks_comment: bool = false
@export var prompt: String = "Falar":
	set(value):
		prompt = value
		if _interactable != null:
			_interactable.prompt = value
## Desligado, ninguém fala com ela (quem dorme, quem está longe).
@export var talkable: bool = true

var _interactable: Interactable
# Quem ela acompanha (o professor apoiado no protagonista), ou nulo.
var _follow: Node2D
var _follow_distance_m: float = 1.0
var _walk: Tween


func _ready() -> void:
	set_physics_process(false)
	if Engine.is_editor_hint():
		return
	_interactable = Interactable.new()
	_interactable.prompt = prompt
	_interactable.interact_priority = 0
	_interactable.interacted.connect(_on_interacted)
	_interactable.enabled = talkable
	add_child(_interactable)


## Liga ou desliga a conversa, para o roteiro.
func set_talkable(value: bool) -> void:
	talkable = value
	if _interactable != null:
		_interactable.enabled = value


func position_m() -> Vector2:
	return global_position / GameConfig.PX_PER_M


## Anda em linha reta até `point_m`, sem desviar de nada (o roteiro escolhe o caminho).
## Devolve o sinal de quando chega.
func walk_to(point_m: Vector2, speed_m: float = WALK_SPEED_M) -> Signal:
	stop_following()
	if _walk != null and _walk.is_valid():
		_walk.kill()
	var time := position_m().distance_to(point_m) / maxf(speed_m, 0.1)
	_walk = create_tween()
	_walk.tween_property(self, "global_position", point_m * GameConfig.PX_PER_M, maxf(time, 0.01))
	return _walk.finished


## Acompanha `target` a `distance_m` metros, sem colisão: para quem vai junto com o grupo
## sem lutar.
func follow(target: Node2D, distance_m: float = 1.0) -> void:
	_follow = target
	_follow_distance_m = maxf(distance_m, 0.1)
	set_physics_process(target != null)


func stop_following() -> void:
	_follow = null
	set_physics_process(false)


func is_following() -> bool:
	return _follow != null


## Anda atrás de quem acompanha, na velocidade de quem anda. O(1).
func _physics_process(delta: float) -> void:
	if not is_instance_valid(_follow):
		stop_following()
		return
	var offset := _follow.global_position - global_position
	var gap := offset.length() - _follow_distance_m * GameConfig.PX_PER_M
	if gap <= 0.0:
		return
	var step := minf(gap, WALK_SPEED_M * 1.6 * GameConfig.PX_PER_M * delta)
	global_position += offset.normalized() * step


func _draw() -> void:
	var radius := RADIUS_M * GameConfig.PX_PER_M
	draw_circle(Vector2.ZERO, radius, color)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Palette.TEXT_OUTLINE, 1.5)
	var initial := display_name.left(1).to_upper()
	if initial.is_empty():
		return
	var font := ThemeDB.fallback_font
	var size := font.get_string_size(initial, HORIZONTAL_ALIGNMENT_CENTER, -1, FONT_SIZE)
	draw_string(
		font,
		Vector2(-size.x * 0.5, size.y * 0.3),
		initial,
		HORIZONTAL_ALIGNMENT_CENTER,
		-1,
		FONT_SIZE,
		Palette.TEXT_OUTLINE
	)


func _on_interacted(by: Player) -> void:
	if dialogue.is_empty() and not comment.is_empty():
		var who := display_name if speaks_comment else Player.SURVIVOR_NAME
		var lines: Array[DialogueLine] = [DialogueLine.of(who, comment)]
		remarked.emit(lines)
	talked.emit(by)
