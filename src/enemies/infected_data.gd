class_name InfectedData
extends Resource
## Dados de um tipo de infectado (RF07), em metros, segundos e graus.
##
## Os valores padrão são os do infectado comum. Cada tipo é um arquivo `.tres` em
## `data/enemies`.

## Forma provisória do tipo, para ele ser reconhecido sem depender só da cor (RV03).
enum Silhouette { ROUND, POINTED }

@export var display_name: String = "Infectado"
@export var silhouette: Silhouette = Silhouette.ROUND
@export var body_radius: float = 0.38
@export var max_health: float = 60.0

@export_group("Movimento")
@export var wander_speed: float = 1.2
@export var chase_speed: float = 5.5
## Velocidade ao ir até a origem de um barulho (SB01).
@export var investigate_speed: float = 3.0
## Tempo parado no lugar do barulho, procurando, antes de voltar a vagar.
@export var investigate_time: float = 3.0
## Distância máxima que ele se afasta do ponto onde está vagando.
@export var wander_radius: float = 3.0

@export_group("Percepção (RF07.6)")
@export var vision_range: float = 12.0
## Abertura total do cone de visão enquanto vaga. Perseguindo, ele enxerga em volta.
@export var vision_cone_degrees: float = 120.0
## Distância em que ele percebe o alvo mesmo de costas.
@export var sense_radius: float = 1.5
## Tempo sem ver o alvo até desistir da perseguição.
@export var lose_target_time: float = 5.0

@export_group("Ataque")
## Distância do alvo em que ele começa a preparar o ataque.
@export var attack_range: float = 1.3
## Tempo de preparação, parado, com o aviso visual do ataque.
@export var attack_windup: float = 0.45
## Distância e duração do bote que vem depois da preparação.
@export var lunge_distance: float = 0.6
@export var lunge_time: float = 0.1
## Alcance e abertura do golpe no fim do bote.
@export var attack_reach: float = 1.1
@export var attack_arc_degrees: float = 100.0
@export var attack_damage: float = 25.0
## Tempo parado depois de atacar.
@export var attack_recovery: float = 0.7

@export_group("Ferimento (SB05)")
## Chance, de 0 a 1, de um golpe que tira vida deixar um ferimento.
@export_range(0.0, 1.0) var injury_chance: float = 0.0
@export var injury_kind: Injury.Kind = Injury.Kind.SCRATCH

@export_group("Fragmentos (CR01)")
## Tipos de evolução dos fragmentos que ele deixa ao morrer ("forca", "vigor").
@export var fragment_types: PackedStringArray = PackedStringArray()
## Chance, de 0 a 1, de deixar um fragmento.
@export_range(0.0, 1.0) var fragment_chance: float = 0.0

@export_group("Experiência (RF09)")
## Experiência que o protagonista ganha quando este infectado morre.
@export_range(0, 10000) var experience: int = 10

@export_group("Derrubado (CB02)")
@export var can_be_knocked_down: bool = true
## Cai com qualquer golpe, não só com o carregado (a mulher de avental, do tutorial de
## combate: ela cai, tenta levantar e precisa de um segundo golpe).
@export var falls_on_any_hit: bool = false
## Tempo no chão até levantar, se não for finalizado.
@export var downed_time: float = 2.0
## Duração do deslize ao ser empurrado pelo golpe carregado.
@export var knockback_time: float = 0.2


## Devolve a lista de problemas encontrados nos valores; vazia quando está tudo certo.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	var positives := {
		"body_radius": body_radius,
		"max_health": max_health,
		"chase_speed": chase_speed,
		"investigate_speed": investigate_speed,
		"vision_range": vision_range,
		"vision_cone_degrees": vision_cone_degrees,
		"lose_target_time": lose_target_time,
		"attack_range": attack_range,
		"attack_windup": attack_windup,
		"lunge_time": lunge_time,
		"attack_reach": attack_reach,
		"attack_arc_degrees": attack_arc_degrees,
		"attack_damage": attack_damage,
		"attack_recovery": attack_recovery,
		"downed_time": downed_time,
		"knockback_time": knockback_time,
	}
	for field: String in positives:
		var value: float = positives[field]
		if value <= 0.0:
			problems.append("%s deve ser maior que zero" % field)
	var non_negatives := {
		"wander_speed": wander_speed,
		"wander_radius": wander_radius,
		"investigate_time": investigate_time,
		"sense_radius": sense_radius,
		"lunge_distance": lunge_distance,
	}
	for field: String in non_negatives:
		var value: float = non_negatives[field]
		if value < 0.0:
			problems.append("%s não pode ser negativo" % field)
	if vision_cone_degrees > 360.0 or attack_arc_degrees > 360.0:
		problems.append("os ângulos não podem passar de 360")
	if injury_chance < 0.0 or injury_chance > 1.0:
		problems.append("injury_chance deve ficar entre 0 e 1")
	for type_id: String in fragment_types:
		if EvolutionType.from_id(type_id) < 0:
			problems.append("fragment_types tem um tipo desconhecido: '%s'" % type_id)
	if experience < 0:
		problems.append("experience não pode ser negativa")
	return problems
