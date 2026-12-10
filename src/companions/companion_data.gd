class_name CompanionData
extends Resource
## Dados de um companheiro (CP01 a CP05), em metros e segundos.
##
## Cada companheiro é um arquivo `.tres` em `data/companions`.

## Forma provisória, para cada um ser reconhecido sem depender só da cor (RV03).
enum Silhouette { SQUARE, TRIANGLE, HEXAGON }

## Nome usado nos dados da história (confiança, falas): minúsculo e sem acento.
@export var id: StringName = &"companheiro"
@export var display_name: String = "Companheiro"
@export var silhouette: Silhouette = Silhouette.SQUARE
@export var body_radius: float = 0.33
@export var max_health: float = 80.0

@export_group("Seguir (CP01 e CP02)")
## Distância do protagonista em que ele para de andar.
@export var follow_distance: float = 1.6
## Folga além de `follow_distance` antes de voltar a andar, para ele não ficar se ajeitando.
@export var follow_slack: float = 0.7
## Quanto ele é mais rápido que o modo do protagonista, para conseguir alcançá-lo.
@export var catch_up_scale: float = 1.1
## Distância a partir da qual ele corre para alcançar, se o protagonista não está agachado.
@export var sprint_distance: float = 6.0
@export var sprint_speed: float = 7.0

@export_group("Luta (CP01)")
## Distância em que ele percebe um infectado que está atrás do grupo.
@export var engage_radius: float = 5.0
## Distância máxima do protagonista até onde ele vai para lutar.
@export var leash_distance: float = 7.0
@export var engage_speed: float = 5.0
@export var attack_range: float = 1.2
@export var attack_windup: float = 0.3
@export var attack_reach: float = 1.5
@export var attack_arc_degrees: float = 100.0
@export var attack_damage: float = 12.0
@export var attack_recovery: float = 0.6
## Tempo sem levar outro golpe depois de um, igual ao do protagonista.
@export var hurt_grace_time: float = 0.4

@export_group("Caído (CB08)")
## Tempo que o jogador segura Interagir para levantá-lo.
@export var revive_hold_time: float = 2.0
## Parte da vida com que ele levanta, de 0 a 1.
@export var revive_health_ratio: float = 0.5


## Devolve a lista de problemas encontrados nos valores; vazia quando está tudo certo.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if String(id).is_empty():
		problems.append("id não pode ser vazio")
	var positives := {
		"body_radius": body_radius,
		"max_health": max_health,
		"follow_distance": follow_distance,
		"catch_up_scale": catch_up_scale,
		"sprint_speed": sprint_speed,
		"engage_radius": engage_radius,
		"leash_distance": leash_distance,
		"engage_speed": engage_speed,
		"attack_range": attack_range,
		"attack_windup": attack_windup,
		"attack_reach": attack_reach,
		"attack_arc_degrees": attack_arc_degrees,
		"attack_damage": attack_damage,
		"attack_recovery": attack_recovery,
		"revive_hold_time": revive_hold_time,
	}
	for field: String in positives:
		var value: float = positives[field]
		if value <= 0.0:
			problems.append("%s deve ser maior que zero" % field)
	if follow_slack < 0.0 or hurt_grace_time < 0.0 or sprint_distance < 0.0:
		problems.append("follow_slack, hurt_grace_time e sprint_distance não podem ser negativos")
	if revive_health_ratio <= 0.0 or revive_health_ratio > 1.0:
		problems.append("revive_health_ratio deve ficar entre 0 e 1")
	if attack_arc_degrees > 360.0:
		problems.append("attack_arc_degrees não pode passar de 360")
	return problems
