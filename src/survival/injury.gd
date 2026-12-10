class_name Injury
extends RefCounted
## Os ferimentos do jogo (SB05): o que cada um faz e com o que é tratado.
##
## Um ferimento vale até ser tratado com o item certo. O tratamento de cada um é uma lista
## de alternativas, e cada alternativa é o conjunto de itens gastos juntos: costas
## distendidas pedem analgésico ou anti-inflamatório; corte pede gaze e atadura.

enum Kind { STRAINED_BACK, CUT, BURN, SCRATCH }

const KINDS: Array[Kind] = [Kind.STRAINED_BACK, Kind.CUT, Kind.BURN, Kind.SCRATCH]
## Costas distendidas: a recarga da esquiva leva 50% mais tempo.
const DODGE_RECHARGE_SCALE: float = 1.5
## Corte: o ataque fica 20% mais fraco.
const ATTACK_DAMAGE_SCALE: float = 0.8
## Queimadura: o golpe carregado leva 50% mais tempo para ficar pronto.
const CHARGE_TIME_SCALE: float = 1.5
## Arranhão: a vida máxima fica 10% menor.
const MAX_HEALTH_SCALE: float = 0.9
## Nos companheiros, que não esquivam nem carregam golpe: com as costas distendidas eles
## andam mais devagar ao seguir o protagonista, e com queimadura demoram mais para bater.
const COMPANION_SPEED_SCALE: float = 0.85
const COMPANION_WINDUP_SCALE: float = 1.5

## Ids estáveis de cada ferimento, para o salvamento.
const IDS: Array[String] = ["costas_distendidas", "corte", "queimadura", "arranhao"]
const NAMES: Array[String] = ["Costas distendidas", "Corte", "Queimadura", "Arranhão"]
const EFFECTS: Array[String] = [
	"recarga da esquiva 50% mais lenta",
	"ataque 20% mais fraco",
	"golpe carregado mais lento",
	"vida máxima 10% menor",
]
const TREATMENT_TEXTS: Array[String] = [
	"analgésico ou anti-inflamatório",
	"gaze e atadura",
	"pomada para queimadura",
	"soro e atadura",
]
const TREATED_TEXTS: Array[String] = [
	"costas distendidas tratadas", "corte tratado", "queimadura tratada", "arranhão tratado"
]


## O ferimento com o id `id`, ou -1.
static func from_id(id: String) -> int:
	return IDS.find(id)


static func display_name(kind: Kind) -> String:
	return NAMES[kind]


## O efeito do ferimento, em poucas palavras.
static func effect_text(kind: Kind) -> String:
	return EFFECTS[kind]


## O tratamento do ferimento, em poucas palavras.
static func treatment_text(kind: Kind) -> String:
	return TREATMENT_TEXTS[kind]


## O aviso de que o ferimento foi tratado, em poucas palavras.
static func treated_text(kind: Kind) -> String:
	return TREATED_TEXTS[kind]


## Aviso curto de que alguém se feriu, com o efeito.
static func notice(person: String, kind: Kind) -> String:
	return "%s: %s (%s)" % [person, NAMES[kind].to_lower(), EFFECTS[kind]]


## As alternativas de tratamento: cada uma é a lista dos itens gastos juntos, pelo `id`.
static func treatments(kind: Kind) -> Array[PackedStringArray]:
	match kind:
		Kind.STRAINED_BACK:
			return [PackedStringArray(["analgesico"]), PackedStringArray(["anti_inflamatorio"])]
		Kind.CUT:
			return [PackedStringArray(["gaze", "atadura"])]
		Kind.BURN:
			return [PackedStringArray(["pomada_queimadura"])]
		_:
			return [PackedStringArray(["soro", "atadura"])]
