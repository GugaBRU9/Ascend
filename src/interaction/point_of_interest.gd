class_name PointOfInterest
extends Node2D
## Um objeto do cenário que o protagonista pode examinar (RF14.2): ele comenta num balão,
## sem pausar o jogo, e um companheiro pode comentar em seguida (CP03).
##
## Interações assim são opcionais e só revelam informação; não mudam a história.

signal examined(by: Player)

## Tempo entre o comentário do protagonista e o do companheiro, em segundos.
const COMPANION_DELAY: float = 1.6
## Distância máxima, em metros, para o companheiro comentar: de longe, ele não viu.
const COMPANION_RANGE_M: float = 8.0

@export var prompt: String = "Examinar"
## O que o protagonista diz ao examinar.
@export_multiline var comment: String = ""
## Quem do grupo comenta em seguida (o `id` do companheiro). Vazio: ninguém.
@export var companion_id: StringName = &""
@export_multiline var companion_comment: String = ""

## O grupo do protagonista, para achar o companheiro que comenta.
var party: Party

var _delay_left: float = 0.0
# O balão do protagonista, para ele dar a vez ao do companheiro em vez de ficar por cima.
var _first_bubble: SpeechBubble


func _ready() -> void:
	var interactable := Interactable.new()
	interactable.prompt = prompt
	interactable.interacted.connect(_on_interacted)
	add_child(interactable)
	set_process(false)


## Só roda enquanto espera a vez do companheiro. O(1).
func _process(delta: float) -> void:
	_delay_left -= delta
	if _delay_left > 0.0:
		return
	set_process(false)
	if not is_instance_valid(party):
		GameLog.warning("poi", "%s: sem grupo, o comentário do companheiro não aparece." % name)
		return
	var companion := party.member(companion_id)
	if companion == null or companion.is_downed():
		return
	var distance := companion.global_position.distance_to(global_position)
	if distance > GameConfig.to_px(COMPANION_RANGE_M):
		return
	if is_instance_valid(_first_bubble):
		_first_bubble.dismiss()
	SpeechBubble.say_on(companion, companion_comment)


func _on_interacted(by: Player) -> void:
	if not comment.is_empty():
		_first_bubble = SpeechBubble.say_on(by, comment)
	if not String(companion_id).is_empty() and not companion_comment.is_empty():
		_delay_left = COMPANION_DELAY
		set_process(true)
	examined.emit(by)
