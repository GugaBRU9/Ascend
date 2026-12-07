@tool
class_name Npc
extends Node2D
## Uma pessoa (ou um bicho) do cenário que não luta nem segue o grupo: a Dona Zélia, o
## professor, a senhora do ponto (RF13). Interagir abre o diálogo dela; sem diálogo, o
## protagonista (ou ela mesma, com `speaks_comment`) diz `comment` num balão.
##
## A aparência é provisória (RV01): um círculo com a inicial. Para uma fala solta, sem
## pausar o jogo, o roteiro usa `say`.

signal talked(by: Player)

const RADIUS_M: float = 0.38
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
## O diálogo de `data/dialogues` que abre ao falar (sem a extensão). Vazio: só o balão.
@export var dialogue: String = ""
@export_multiline var comment: String = ""
## Ligado, quem diz `comment` é a própria pessoa, e não o protagonista.
@export var speaks_comment: bool = false
@export var prompt: String = "Falar"

var _interactable: Interactable


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_interactable = Interactable.new()
	_interactable.prompt = prompt
	_interactable.interact_priority = 0
	_interactable.interacted.connect(_on_interacted)
	add_child(_interactable)


## Liga ou desliga a conversa, para o roteiro.
func set_talkable(value: bool) -> void:
	if _interactable != null:
		_interactable.enabled = value


## Uma fala solta num balão, sem pausar o jogo.
func say(text: String) -> SpeechBubble:
	return SpeechBubble.say_on(self, text)


func position_m() -> Vector2:
	return global_position / GameConfig.PX_PER_M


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
	if dialogue.is_empty():
		if not comment.is_empty():
			SpeechBubble.say_on(self if speaks_comment else by, comment)
	talked.emit(by)
