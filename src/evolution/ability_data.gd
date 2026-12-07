class_name AbilityData
extends Resource
## Uma habilidade ativa (RF12.4 e CB07): o tipo que a libera, o efeito e os números. Os
## arquivos ficam em `data/evolution/habilidades` e são listados em `AbilityCatalog`.
##
## `amount` muda de sentido com o efeito: bônus de passo (Disparada), dano (Pancada,
## Descarga, Tremor), dano por segundo (Labareda) ou cura (Maré). A força da habilidade
## multiplica `amount` e, no atordoamento, `duration`.

enum Effect { DASH, STRIKE, BURN_CONE, SHOCK_BURST, HEAL_SLOW, QUAKE }

## Atordoamento máximo da Descarga, em segundos, com qualquer força.
const MAX_STUN: float = 3.0
## Lentidão que a Maré deixa nos infectados em volta.
const HEAL_SLOW_FRACTION: float = 0.4

@export var id: StringName = &""
@export var display_name: String = ""
## O tipo de evolução que libera a habilidade ("velocidade", "fogo"...).
@export var type_id: String = ""
@export var effect: Effect = Effect.DASH
@export var cooldown: float = 10.0
## Alcance, em metros, em volta do protagonista ou à frente dele.
@export var radius_m: float = 3.0
## Abertura do golpe ou do cone; 360 é em volta.
@export_range(1.0, 360.0) var arc_degrees: float = 360.0
@export var amount: float = 0.0
@export var duration: float = 0.0
@export var knockback: float = 0.0
## Barulho que ela faz (SB01).
@export var noise_radius: float = 6.0


func type() -> int:
	return EvolutionType.from_id(type_id)


## O efeito com a força `power` (1 sem pontos além do necessário), em uma frase.
func describe(power: float = 1.0) -> String:
	var value := FragmentText.number(amount * power)
	var radius := FragmentText.number(radius_m)
	var seconds := FragmentText.number(duration)
	var texts := {
		Effect.DASH:
		"Por %s s, passo %s mais rápido." % [seconds, FragmentText.percent(amount * power)],
		Effect.STRIKE: "Golpe à frente, até %s m: %s de dano, e derruba." % [radius, value],
		Effect.BURN_CONE:
		(
			"Fogo à frente, até %s m: queima por %s s, %s de dano por segundo."
			% [radius, seconds, value]
		),
		Effect.SHOCK_BURST:
		(
			"Descarga em volta, até %s m: %s de dano e atordoa por %s s."
			% [radius, value, FragmentText.number(stun_time(power))]
		),
		Effect.HEAL_SLOW:
		(
			"Cura %s de vida e deixa %s mais lentos os infectados até %s m."
			% [value, FragmentText.percent(HEAL_SLOW_FRACTION), radius]
		),
		Effect.QUAKE: "Derruba e empurra quem está até %s m, com %s de dano." % [radius, value],
	}
	return texts.get(effect, "") as String


func stun_time(power: float) -> float:
	return minf(duration * power, MAX_STUN)


## Devolve a lista de problemas encontrados; vazia quando está tudo certo.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if String(id).is_empty() or display_name.strip_edges().is_empty():
		problems.append("falta id ou nome")
	if not EvolutionType.is_valid(type()):
		problems.append("tipo desconhecido '%s'" % type_id)
	if cooldown <= 0.0 or radius_m <= 0.0:
		problems.append("recarga e alcance devem ser maiores que zero")
	if amount < 0.0 or duration < 0.0 or knockback < 0.0 or noise_radius < 0.0:
		problems.append("valores não podem ser negativos")
	return problems
