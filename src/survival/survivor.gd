class_name Survivor
extends RefCounted
## Ficha de sobrevivência de uma pessoa do grupo: vida, ferimentos, mochila (SB04 a
## SB07) e o núcleo de encaixes da arma que ela leva (CR01).
##
## O protagonista e cada companheiro têm uma. As regras de itens, de cura e de descanso
## trabalham com a lista de fichas do grupo, sem depender dos nós de cena.

var id: StringName
var display_name: String
var health: HealthModel
var injuries: InjurySet = InjurySet.new()
var backpack: Backpack = Backpack.new()
## O núcleo da arma desta pessoa. Por enquanto só o do protagonista age em combate.
var weapon_core: FragmentCore = FragmentCore.new()


func _init(survivor_id: StringName, survivor_name: String, health_model: HealthModel) -> void:
	id = survivor_id
	display_name = survivor_name
	health = health_model
	injuries.changed.connect(_apply_max_health)


## Verdadeiro para quem está sem vida: o companheiro caído (CB08) ou o protagonista morto.
func is_down() -> bool:
	return health.is_dead()


# O arranhão diminui a vida máxima enquanto não é tratado (SB05).
func _apply_max_health() -> void:
	health.max_health_scale = injuries.max_health_scale()
