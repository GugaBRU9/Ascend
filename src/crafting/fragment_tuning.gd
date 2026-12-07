class_name FragmentTuning
extends Resource
## Os números do engaste (CR01 a CR03 e CR08): o efeito de cada tipo, o tempo entre os
## pulsos de cada gatilho, a ressonância e os limites que seguram os números (CD04).
##
## Os efeitos crescem com o poder do fragmento (1 a 3): os valores "por poder" são
## multiplicados por ele. Fica em `data/crafting/fragmentos.tres`, para o balanceamento
## mudar sem tocar no código (CR08).

const PATH: String = "res://data/crafting/fragmentos.tres"

static var _shared: FragmentTuning

@export_group("Pulsos (gatilhos)")
## Raio, em metros, dos pulsos que atingem os infectados em volta do protagonista.
@export var pulse_radius: float = 2.5
## Tempo mínimo entre dois pulsos do mesmo fragmento, por gatilho, em segundos.
@export var on_hit_cooldown: float = 3.0
@export var on_hurt_cooldown: float = 4.0
@export var periodic_interval: float = 6.0
## Quanto dura um reforço temporário (Velocidade, Força, Ar).
@export var buff_time: float = 4.0
## Todos os encaixes com o mesmo tipo multiplicam os efeitos dele (CR03).
@export var resonance_scale: float = 1.5

@export_group("Velocidade")
@export var speed_passive: float = 0.04
@export var speed_pulse: float = 0.12
@export_group("Força")
@export var strength_passive: float = 0.06
@export var strength_pulse: float = 0.15
@export_group("Vigor")
## Parte do dano recebido que deixa de entrar, por poder.
@export var vigor_passive: float = 0.05
@export var vigor_pulse_heal: float = 5.0
@export_group("Mente")
## Quanto mais rápido a esquiva recarrega, por poder.
@export var mind_passive: float = 0.08
@export_group("Fogo")
## Dano por segundo da queimadura de cada golpe, por poder.
@export var fire_passive_dps: float = 2.0
@export var fire_pulse_dps: float = 3.0
@export var burn_time: float = 3.0
@export_group("Energia")
## Parte do dano do golpe que salta para outro infectado perto do alvo, por poder.
@export var energy_chain: float = 0.25
@export var energy_chain_radius: float = 2.5
@export var stun_base: float = 0.3
@export var stun_per_power: float = 0.2
@export_group("Água")
## Quanto o golpe deixa o alvo mais lento, por poder.
@export var water_slow: float = 0.15
@export var water_pulse_heal: float = 3.0
@export var water_pulse_slow: float = 0.3
@export var slow_time: float = 2.0
@export_group("Terra")
@export var earth_passive: float = 0.04
## Empurrão de cada golpe, em metros por poder.
@export var earth_push: float = 0.3
@export var earth_pulse_push_base: float = 1.0
@export var earth_pulse_push: float = 0.5
@export_group("Ar")
## Alcance a mais do golpe, em metros por poder.
@export var air_reach: float = 0.12
@export var air_pulse_reach: float = 0.3

@export_group("Combinações de vizinhos")
## Fogo com Ar: a queimadura do golpe passa para quem está até este raio do alvo.
@export var spread_radius: float = 2.0
@export var spread_dps: float = 2.0
## Água com Energia: um choque a cada tantos golpes que acertam.
@export var shock_every: int = 4
@export var shock_damage: float = 8.0
@export var shock_stun: float = 0.6
## Terra com Força: o golpe carregado derruba quem está até este raio do alvo.
@export var quake_radius: float = 1.5
@export var quake_knockback: float = 1.5

@export_group("Limites (CD04)")
@export var max_speed_bonus: float = 0.4
@export var max_damage_bonus: float = 0.6
@export var max_damage_reduction: float = 0.5
@export var max_dodge_bonus: float = 0.5
@export var max_reach_bonus: float = 0.8
@export var max_slow: float = 0.6


## O ajuste do jogo, lido uma vez só. Um arquivo inválido cai nos valores padrão, com o
## motivo no log.
static func shared() -> FragmentTuning:
	if _shared != null:
		return _shared
	var loaded := load(PATH) as FragmentTuning if ResourceLoader.exists(PATH) else null
	if loaded == null:
		GameLog.error("engaste", "Não foi possível ler %s; usando os valores padrão." % PATH)
		loaded = FragmentTuning.new()
	var problems := loaded.validate()
	if not problems.is_empty():
		GameLog.error("engaste", "Ajuste do engaste inválido (%s)." % ", ".join(problems))
		loaded = FragmentTuning.new()
	_shared = loaded
	return _shared


## Devolve a lista de problemas encontrados nos valores; vazia quando está tudo certo.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	var positives := {
		"pulse_radius": pulse_radius,
		"on_hit_cooldown": on_hit_cooldown,
		"on_hurt_cooldown": on_hurt_cooldown,
		"periodic_interval": periodic_interval,
		"buff_time": buff_time,
		"burn_time": burn_time,
		"slow_time": slow_time,
		"energy_chain_radius": energy_chain_radius,
		"spread_radius": spread_radius,
		"quake_radius": quake_radius,
	}
	for field: String in positives:
		if (positives[field] as float) <= 0.0:
			problems.append("%s deve ser maior que zero" % field)
	if resonance_scale < 1.0:
		problems.append("resonance_scale não pode ser menor que 1")
	if shock_every < 1:
		problems.append("shock_every deve ser pelo menos 1")
	var fractions := {
		"max_speed_bonus": max_speed_bonus,
		"max_damage_reduction": max_damage_reduction,
		"max_dodge_bonus": max_dodge_bonus,
		"max_slow": max_slow,
	}
	for field: String in fractions:
		var value := fractions[field] as float
		if value < 0.0 or value >= 1.0:
			problems.append("%s deve ficar entre 0 e 1" % field)
	return problems
