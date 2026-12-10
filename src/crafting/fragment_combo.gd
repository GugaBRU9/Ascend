class_name FragmentCombo
extends RefCounted
## As combinações de fragmentos em encaixes vizinhos (CR01, item 4): dois tipos lado a
## lado geram um efeito extra. As três do documento; as outras ficam para o
## balanceamento (CR08).

enum Kind { SPREADING_FLAMES, AREA_SHOCK, QUAKE }

const KINDS: Array[Kind] = [Kind.SPREADING_FLAMES, Kind.AREA_SHOCK, Kind.QUAKE]
## Os dois tipos de cada combinação, em qualquer ordem.
const PAIRS: Array[Array] = [
	[EvolutionType.Kind.FIRE, EvolutionType.Kind.AIR],
	[EvolutionType.Kind.WATER, EvolutionType.Kind.ENERGY],
	[EvolutionType.Kind.EARTH, EvolutionType.Kind.STRENGTH],
]
const IDS: Array[String] = ["chamas_que_se_espalham", "choque_em_area", "impacto_que_derruba"]
const NAMES: Array[String] = ["Chamas que se espalham", "Choque em área", "Impacto que derruba"]
const NONE: int = -1


## A combinação de dois tipos vizinhos, ou `NONE`. O(3).
static func of(first: int, second: int) -> int:
	for kind: Kind in KINDS:
		var pair := PAIRS[kind]
		if (pair[0] == first and pair[1] == second) or (pair[0] == second and pair[1] == first):
			return kind
	return NONE


static func display_name(kind: int) -> String:
	return NAMES[kind] if kind >= 0 and kind < NAMES.size() else "?"


## O que a combinação faz, com os números do ajuste.
static func describe(kind: int, t: FragmentTuning = null) -> String:
	var values := t if t != null else FragmentTuning.shared()
	match kind:
		Kind.SPREADING_FLAMES:
			return (
				"Cada golpe que acerta queima o alvo e quem está a até %s m dele."
				% (FragmentText.number(values.spread_radius))
			)
		Kind.AREA_SHOCK:
			return (
				"A cada %d golpes que acertam, um choque em volta do alvo atordoa por %s s."
				% [values.shock_every, FragmentText.number(values.shock_stun)]
			)
		Kind.QUAKE:
			return (
				"O golpe carregado derruba também quem está a até %s m do alvo."
				% (FragmentText.number(values.quake_radius))
			)
	return ""


## O texto do catálogo de descobertas (CR05): "Engaste: Fogo + Ar → Chamas que se
## espalham".
static func catalog_text(kind: int) -> String:
	var pair := PAIRS[kind]
	return (
		"Engaste: %s + %s → %s"
		% [EvolutionType.display_name(pair[0]), EvolutionType.display_name(pair[1]), NAMES[kind]]
	)
