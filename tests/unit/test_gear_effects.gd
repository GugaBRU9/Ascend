extends TestCase
## CR01 a CR03 e CD04: o que o núcleo dá em jogo. Os passivos somam e param nos limites;
## a ressonância multiplica; os pulsos respeitam o tempo de espera de cada gatilho; os
## periódicos só disparam em combate; os reforços acabam sozinhos.

const PASSIVE := Fragment.Trigger.PASSIVE

var _tuning: FragmentTuning


func before_each() -> void:
	_tuning = FragmentTuning.new()


func test_passives_add_up() -> void:
	var core := FragmentCore.new(FragmentCore.Rarity.LEGENDARY)
	core.insert(0, Fragment.new(EvolutionType.Kind.STRENGTH, PASSIVE, 2))
	core.insert(1, Fragment.new(EvolutionType.Kind.VIGOR, PASSIVE, 1))
	core.insert(2, Fragment.new(EvolutionType.Kind.EARTH, PASSIVE, 1))
	core.insert(3, Fragment.new(EvolutionType.Kind.AIR, PASSIVE, 2))
	core.insert(4, Fragment.new(EvolutionType.Kind.FIRE, PASSIVE, 1))
	var stats := GearStats.from_core(core, _tuning)
	assert_almost(stats.damage_bonus, 0.12, "Força: +6% por poder", 0.0001)
	assert_almost(stats.damage_reduction, 0.09, "Vigor e Terra somam a defesa", 0.0001)
	assert_almost(stats.reach_bonus, 0.24, "Ar: alcance", 0.0001)
	assert_almost(stats.push_m, 0.3, "Terra: empurrão", 0.0001)
	assert_almost(stats.burn_dps, 2.0, "Fogo: queimadura", 0.0001)
	assert_eq(stats.pulses.size(), 0, "nenhum pulso")
	assert_false(stats.strikes_plainly(), "os golpes fazem algo a mais")


func test_bonuses_stop_at_the_limits() -> void:
	var core := FragmentCore.new(FragmentCore.Rarity.LEGENDARY)
	for slot: int in 6:
		core.insert(slot, Fragment.new(EvolutionType.Kind.SPEED, PASSIVE, 2))
	var stats := GearStats.from_core(core, _tuning)
	assert_almost(stats.speed_bonus, _tuning.max_speed_bonus, "a velocidade para no limite", 0.0001)
	assert_eq(stats.resonance, EvolutionType.Kind.SPEED, "e ressoa")


func test_resonance_multiplies_its_type() -> void:
	var core := FragmentCore.new()
	for slot: int in 3:
		core.insert(slot, Fragment.new(EvolutionType.Kind.STRENGTH, PASSIVE, 1))
	var stats := GearStats.from_core(core, _tuning)
	assert_almost(stats.damage_bonus, 0.06 * 3 * 1.5, "3 de Força com ressonância (CR03)", 0.0001)


func test_on_hit_pulses_wait_their_cooldown() -> void:
	var effects := _effects_with(
		[Fragment.new(EvolutionType.Kind.FIRE, Fragment.Trigger.ON_HIT, 1)]
	)
	assert_eq(effects.on_hit().size(), 1, "o primeiro golpe dispara")
	assert_eq(effects.on_hit().size(), 0, "o seguinte espera")
	effects.tick(_tuning.on_hit_cooldown, false)
	assert_eq(effects.on_hit().size(), 1, "depois do tempo, dispara de novo")
	assert_eq(effects.on_hurt().size(), 0, "receber dano não dispara um pulso de ataque")


func test_periodic_pulses_only_in_combat() -> void:
	var effects := _effects_with(
		[Fragment.new(EvolutionType.Kind.WATER, Fragment.Trigger.PERIODIC, 1)]
	)
	assert_eq(effects.tick(_tuning.periodic_interval, false).size(), 0, "fora de combate, não")
	assert_true(effects.periodic_due(0.0), "mas fica pronto")
	assert_eq(effects.tick(0.1, true).size(), 1, "em combate, dispara")
	assert_eq(effects.tick(1.0, true).size(), 0, "e espera o intervalo")
	assert_eq(effects.tick(_tuning.periodic_interval, true).size(), 1, "até o próximo")


func test_buffs_end_by_themselves() -> void:
	var effects := _effects_with([])
	var calls := [0]
	effects.changed.connect(func() -> void: calls[0] += 1)
	effects.start_buff(EvolutionType.Kind.STRENGTH, 0.3)
	assert_almost(effects.damage_scale(), 1.3, "o reforço soma ao dano", 0.0001)
	effects.start_buff(EvolutionType.Kind.STRENGTH, 0.1)
	assert_almost(effects.damage_scale(), 1.3, "um reforço menor não troca o maior", 0.0001)
	effects.tick(_tuning.buff_time + 0.1, false)
	assert_almost(effects.damage_scale(), 1.0, "e acaba sozinho", 0.0001)
	assert_eq(calls[0], 3, "avisando quando começa e quando acaba")
	effects.start_buff(EvolutionType.Kind.SPEED, 0.9)
	assert_almost(effects.move_scale(), 1.0 + _tuning.max_speed_bonus, "com limite", 0.0001)
	assert_true(effects.recovery_time_scale() < 1.0, "e o ataque fica mais rápido")


func test_area_shock_every_few_hits() -> void:
	var core := FragmentCore.new()
	core.insert(0, Fragment.new(EvolutionType.Kind.WATER, PASSIVE, 1))
	core.insert(1, Fragment.new(EvolutionType.Kind.ENERGY, PASSIVE, 1))
	var effects := GearEffects.new(_tuning)
	effects.set_core(core)
	var shocks := 0
	for _hit: int in _tuning.shock_every * 2:
		effects.on_hit()
		if effects.shock_due():
			shocks += 1
	assert_eq(shocks, 2, "um choque a cada %d golpes" % _tuning.shock_every)


func _effects_with(fragments: Array) -> GearEffects:
	var core := FragmentCore.new(FragmentCore.Rarity.LEGENDARY)
	for index: int in fragments.size():
		core.insert(index, fragments[index] as Fragment)
	var effects := GearEffects.new(_tuning)
	effects.set_core(core)
	return effects
