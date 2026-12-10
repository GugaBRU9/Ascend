class_name EvolutionTuning
extends Resource
## Os números da evolução (RF09, RF12 e CD04), num arquivo editável no editor:
## `data/evolution/evolucao.tres`. São valores iniciais, para balancear jogando.
##
## Cada tipo dá bônus com retorno decrescente: `teto · p / (p + meio)`, com p pontos no
## tipo. O bônus nunca passa do teto e chega à metade dele com `half_points` pontos, então
## empilhar tudo num tipo rende cada vez menos (CD04).

const PATH: String = "res://data/evolution/evolucao.tres"

static var _shared: EvolutionTuning

@export_group("Níveis (RF09)")
## Nível máximo desta versão: o estágio 1 completo.
@export var level_cap: int = 10
@export var levels_per_stage: int = 10
## Experiência para passar do nível n ao n+1: `base · n^expoente`.
@export var xp_base: float = 20.0
@export var xp_exponent: float = 1.4
## Pontos para distribuir no nível 1 e a cada nível novo.
@export var start_points: int = 3
@export var points_per_level: int = 2
## Bônus de cada estágio acima do primeiro, em dano e vida máxima (RF09).
@export var stage_bonus: float = 0.05

@export_group("Retorno decrescente (CD04)")
## Pontos num tipo para chegar à metade do teto do bônus.
@export var half_points: float = 5.0

@export_group("Tetos de cada tipo")
@export var speed_move: float = 0.25
@export var speed_recovery: float = 0.25
@export var strength_damage: float = 0.5
@export var vigor_health: float = 60.0
@export var vigor_reduction: float = 0.15
@export var mind_cooldown: float = 0.4
@export var air_dodge: float = 0.4
@export var air_reach: float = 0.4
@export var earth_reduction: float = 0.15
## Quanto a força de uma habilidade cresce com os pontos no tipo dela.
@export var ability_power: float = 1.0

@export_group("Habilidades e redistribuição")
## Pontos num tipo que liberam a habilidade dele (RF12.4).
@export var ability_unlock_points: int = 3
## Tirar um ponto custa esta fração da experiência do nível atual (RF05.1).
@export var respec_cost_ratio: float = 0.15


## O ajuste do jogo, lido uma vez só. Um arquivo inválido cai nos valores padrão, com o
## motivo no log.
static func shared() -> EvolutionTuning:
	if _shared != null:
		return _shared
	var loaded := load(PATH) as EvolutionTuning if ResourceLoader.exists(PATH) else null
	if loaded == null:
		GameLog.error("evolucao", "Não foi possível ler %s; usando os valores padrão." % PATH)
		loaded = EvolutionTuning.new()
	var problems := loaded.validate()
	if not problems.is_empty():
		GameLog.error("evolucao", "Ajuste da evolução inválido (%s)." % ", ".join(problems))
		loaded = EvolutionTuning.new()
	_shared = loaded
	return _shared


## Devolve a lista de problemas encontrados nos valores; vazia quando está tudo certo.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if level_cap < 1 or level_cap > 100:
		problems.append("level_cap deve ficar entre 1 e 100")
	if levels_per_stage < 1:
		problems.append("levels_per_stage deve ser pelo menos 1")
	if xp_base < 1.0 or xp_exponent < 1.0 or xp_exponent > 3.0:
		problems.append("xp_base deve ser pelo menos 1 e xp_exponent ficar entre 1 e 3")
	if start_points < 0 or points_per_level < 0 or ability_unlock_points < 1:
		problems.append("pontos não podem ser negativos, e liberar pede pelo menos 1")
	if half_points <= 0.0:
		problems.append("half_points deve ser maior que zero")
	if respec_cost_ratio < 0.0 or respec_cost_ratio > 1.0:
		problems.append("respec_cost_ratio deve ficar entre 0 e 1")
	var fractions := {
		"speed_move": speed_move,
		"speed_recovery": speed_recovery,
		"vigor_reduction": vigor_reduction,
		"mind_cooldown": mind_cooldown,
		"air_dodge": air_dodge,
		"earth_reduction": earth_reduction,
	}
	for field: String in fractions:
		var value := fractions[field] as float
		if value < 0.0 or value >= 1.0:
			problems.append("%s deve ficar entre 0 e 1" % field)
	var others := [stage_bonus, strength_damage, vigor_health, air_reach, ability_power]
	for value: float in others:
		if value < 0.0:
			problems.append("os tetos não podem ser negativos")
			break
	return problems
