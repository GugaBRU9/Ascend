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


## Copia a ficha para um dicionário de tipos simples, para o salvamento: vida, ferimentos,
## mochila e núcleo da arma.
func to_dict() -> Dictionary:
	return {
		"id": String(id),
		"health": health.current,
		"injuries": injuries.to_list(),
		"backpack": backpack.to_list(),
		"core": weapon_core.to_dict(),
	}


## Restaura ferimentos, mochila e vida de um dicionário salvo. A vida entra por último,
## depois dos ferimentos (que mudam a vida máxima), e fica entre `min_health` e o máximo.
## O núcleo não é trocado aqui: quem o usa precisa acompanhar a troca (`core_from`).
func restore(data: Dictionary, problems: PackedStringArray, min_health: float) -> void:
	injuries.restore(data.get("injuries", []), problems)
	backpack.restore(data.get("backpack", []), problems)
	var saved := JsonValues.number(data.get("health"), -1.0)
	if saved < 0.0:
		problems.append("vida de %s inválida; volta cheia" % display_name)
		saved = health.max_health()
	health.current = clampf(saved, minf(min_health, health.max_health()), health.max_health())


## O núcleo salvo em `data`, conferido; um núcleo comum vazio se faltar.
static func core_from(data: Dictionary, problems: PackedStringArray) -> FragmentCore:
	var core: Variant = data.get("core")
	if not core is Dictionary:
		problems.append("núcleo ausente; volta vazio")
		return FragmentCore.new()
	return FragmentCore.from_dict(core as Dictionary, problems)
