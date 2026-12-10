class_name PointOfInterest
extends Node2D
## Um objeto do cenário que o protagonista pode examinar (RF14.2): ele comenta numa
## conversa, que para o jogo, e um companheiro por perto pode comentar em seguida, na
## mesma conversa (CP03).
##
## Interações assim são opcionais e só revelam informação; não mudam a história.

signal examined(by: Player)
## Pedido de conversa com os comentários; quem atende é o `GameLevel`.
signal remarked(lines: Array[DialogueLine])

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


func _ready() -> void:
	var interactable := Interactable.new()
	interactable.prompt = prompt
	interactable.interacted.connect(_on_interacted)
	add_child(interactable)


## As falas de quem examina agora: o comentário do protagonista e, se o companheiro está
## por perto e de pé, o dele. O(1).
func remark_lines() -> Array[DialogueLine]:
	var lines: Array[DialogueLine] = []
	if not comment.is_empty():
		lines.append(DialogueLine.of(Player.SURVIVOR_NAME, comment))
	var companion := _commenting_companion()
	if companion != null:
		lines.append(DialogueLine.of(companion.data.display_name, companion_comment))
	return lines


# O companheiro que comenta, se ele está no grupo, de pé e perto o bastante para ter visto.
func _commenting_companion() -> Companion:
	if String(companion_id).is_empty() or companion_comment.is_empty():
		return null
	if not is_instance_valid(party):
		GameLog.warning("poi", "%s: sem grupo, o comentário do companheiro não aparece." % name)
		return null
	var companion := party.member(companion_id)
	if companion == null or companion.is_downed():
		return null
	var distance := companion.global_position.distance_to(global_position)
	return companion if distance <= GameConfig.to_px(COMPANION_RANGE_M) else null


func _on_interacted(by: Player) -> void:
	var lines := remark_lines()
	if not lines.is_empty():
		remarked.emit(lines)
	examined.emit(by)
