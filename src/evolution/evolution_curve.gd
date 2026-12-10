class_name EvolutionCurve
extends RefCounted
## As contas da progressão (RF09 e CD04): experiência por nível, estágio, pontos ganhos e o
## retorno decrescente dos bônus. Só funções estáticas, sem estado.
##
## Os números são inteiros de 64 bits e a experiência por nível cresce como potência, não
## como exponencial: no nível 100, com os valores iniciais, são cerca de 12 600 (CD03).


## Experiência para passar do nível `level` ao seguinte. O(1).
static func xp_to_next(level: int, t: EvolutionTuning) -> int:
	var safe_level := clampi(level, 1, 100)
	return maxi(roundi(t.xp_base * pow(safe_level, t.xp_exponent)), 1)


## O estágio de um nível: 1 a 10 é o estágio 1, 11 a 20 o estágio 2 (RF09). O(1).
static func stage_of(level: int, t: EvolutionTuning) -> int:
	return (maxi(level, 1) - 1) / t.levels_per_stage + 1


## Os pontos ganhos até o nível `level`, contando os do começo. O(1).
static func points_at(level: int, t: EvolutionTuning) -> int:
	return t.start_points + (maxi(level, 1) - 1) * t.points_per_level


## Bônus com retorno decrescente: `cap · p / (p + half)`. Zero sem pontos, metade do teto
## com `half` pontos e nunca o teto inteiro. O(1).
static func diminishing(cap: float, points: int, half: float) -> float:
	if points <= 0 or half <= 0.0:
		return 0.0
	return cap * points / (points + half)
