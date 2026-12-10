class_name GearEffects
extends RefCounted
## O engaste em jogo (CR01): os tempos de espera de cada fragmento de pulso, os reforços
## temporários e a contagem de golpes do choque em área.
##
## Regra pura. Quem joga avisa os acontecimentos (`on_hit`, `on_hurt`, `tick`) e recebe
## os fragmentos cujo pulso disparou agora; quem aplica o pulso no mundo é o
## `GearApplier`. As escalas devolvidas aqui juntam o bônus fixo do núcleo e o reforço em
## curso, sem passar dos limites (CD04).

## Avisado quando um reforço começa ou acaba: as escalas mudaram.
signal changed

var stats: GearStats = GearStats.new()
var tuning: FragmentTuning

# Tempo de espera de cada pulso, na ordem de `stats.pulses`.
var _cooldowns: PackedFloat32Array = PackedFloat32Array()
# Reforços temporários: quanto e por quanto tempo, por tipo.
var _buff_amount: Dictionary = {}
var _buff_left: Dictionary = {}
var _hits: int = 0


func _init(values: FragmentTuning = null) -> void:
	tuning = values if values != null else FragmentTuning.shared()


## Troca o que o núcleo dá. Os pulsos periódicos recomeçam a contar; os reforços em curso
## continuam.
func set_core(core: FragmentCore) -> void:
	stats = GearStats.from_core(core, tuning)
	_cooldowns.resize(stats.pulses.size())
	for index: int in stats.pulses.size():
		var periodic := stats.pulses[index].trigger == Fragment.Trigger.PERIODIC
		_cooldowns[index] = tuning.periodic_interval if periodic else 0.0
	_hits = 0
	changed.emit()


## Passa o tempo. Devolve os índices dos pulsos periódicos que disparam agora; fora de
## combate eles esperam prontos. O(p), com p pulsos.
func tick(delta: float, in_combat: bool) -> PackedInt32Array:
	var fired := PackedInt32Array()
	for index: int in _cooldowns.size():
		_cooldowns[index] = maxf(_cooldowns[index] - delta, 0.0)
		var pulse := stats.pulses[index]
		if pulse.trigger == Fragment.Trigger.PERIODIC and in_combat and _cooldowns[index] <= 0.0:
			_cooldowns[index] = tuning.periodic_interval
			fired.append(index)
	var ended := false
	for kind: int in _buff_left.keys():
		_buff_left[kind] = (_buff_left[kind] as float) - delta
		if (_buff_left[kind] as float) <= 0.0:
			_buff_left.erase(kind)
			_buff_amount.erase(kind)
			ended = true
	if ended:
		changed.emit()
	return fired


## Verdadeiro se um pulso periódico fica pronto ao passar `delta`: só então vale
## procurar se há combate.
func periodic_due(delta: float) -> bool:
	for index: int in _cooldowns.size():
		if stats.pulses[index].trigger == Fragment.Trigger.PERIODIC:
			if _cooldowns[index] - delta <= 0.0:
				return true
	return false


## Um golpe acertou. Devolve os pulsos "ao atacar" que disparam.
func on_hit() -> PackedInt32Array:
	_hits += 1
	return _fire(Fragment.Trigger.ON_HIT, tuning.on_hit_cooldown)


## O protagonista foi atingido. Devolve os pulsos "ao receber dano" que disparam.
func on_hurt() -> PackedInt32Array:
	return _fire(Fragment.Trigger.ON_HURT, tuning.on_hurt_cooldown)


## Verdadeiro no golpe que solta o choque em área (Água com Energia): a cada
## `shock_every` golpes que acertam.
func shock_due() -> bool:
	return (
		stats.has_combo(FragmentCombo.Kind.AREA_SHOCK)
		and _hits > 0
		and _hits % tuning.shock_every == 0
	)


## O tamanho do pulso: poder vezes a ressonância.
func pulse_strength(index: int) -> float:
	return stats.pulses[index].power * stats.pulse_scales[index]


## Começa ou renova um reforço temporário de Velocidade, Força ou Ar. Fica o maior.
func start_buff(kind: EvolutionType.Kind, amount: float) -> void:
	_buff_amount[kind] = maxf(amount, _buff_amount.get(kind, 0.0) as float)
	_buff_left[kind] = tuning.buff_time
	changed.emit()


func buff(kind: EvolutionType.Kind) -> float:
	return _buff_amount.get(kind, 0.0) as float


func move_scale() -> float:
	return 1.0 + _speed_bonus()


## Multiplica o tempo parado depois de cada golpe: mais velocidade, menos espera.
func recovery_time_scale() -> float:
	return 1.0 / (1.0 + _speed_bonus())


func damage_scale() -> float:
	var bonus := stats.damage_bonus + buff(EvolutionType.Kind.STRENGTH)
	return 1.0 + minf(bonus, tuning.max_damage_bonus)


func damage_taken_scale() -> float:
	return 1.0 - stats.damage_reduction


func dodge_recharge_scale() -> float:
	return 1.0 - stats.dodge_bonus


func reach_bonus() -> float:
	return minf(stats.reach_bonus + buff(EvolutionType.Kind.AIR), tuning.max_reach_bonus)


func _speed_bonus() -> float:
	return minf(stats.speed_bonus + buff(EvolutionType.Kind.SPEED), tuning.max_speed_bonus)


func _fire(trigger: Fragment.Trigger, cooldown: float) -> PackedInt32Array:
	var fired := PackedInt32Array()
	for index: int in stats.pulses.size():
		if stats.pulses[index].trigger == trigger and _cooldowns[index] <= 0.0:
			_cooldowns[index] = cooldown
			fired.append(index)
	return fired
