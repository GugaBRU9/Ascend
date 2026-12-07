extends FlowCase
## Fluxo da etapa 7b: o engaste (CR01 a CR06). A bancada encaixa e tira fragmentos pelas
## mochilas e anota as combinações no catálogo; os fragmentos mudam o protagonista e o
## combate (bônus, queimadura, combinação de vizinhos e pulso ao receber dano). Entrada
## simulada e física real.

const START := Vector2(20.0, 20.0)
const FIRE := EvolutionType.Kind.FIRE
const PASSIVE := Fragment.Trigger.PASSIVE

var _player: Player
var _field: EnemyField
var _hud: GameHud
var _menus: GameMenus


func before_each() -> void:
	_player = spawn_player(START)
	_field = spawn_field(_player)
	var party := spawn_party(_player, _field)
	_hud = GameHud.new()
	_hud.player = _player
	_hud.enemy_field = _field
	_hud.party = party
	world.add_child(_hud)
	_menus = GameMenus.new()
	_menus.player = _player
	_menus.party = party
	world.add_child(_menus)


func test_the_workbench_inserts_and_removes_fragments() -> void:
	var backpack := _player.survivor.backpack
	backpack.add(Fragment.new(FIRE, Fragment.Trigger.ON_HIT, 1).item())
	backpack.add(Fragment.new(EvolutionType.Kind.AIR, PASSIVE, 1).item())
	await frames(5)
	assert_true(_menus.open_socket(), "a bancada abre")
	await frames(3)
	var socket := _menus.socket
	assert_true(tree.paused, "e pausa o jogo (UI06)")
	assert_eq(socket.summary_text(), "Pé de cabra (comum): 0 de 3 encaixes, energia 0 de 5", "")
	assert_eq(socket.slot_list().size(), 3, "a arma comum tem 3 encaixes (CR01)")
	await _tap_ui(MenuInput.ACCEPT)
	assert_eq(socket.level(), SocketMenu.Level.CHOICE, "confirmar abre a escolha do encaixe")
	assert_eq(socket.choice_list().selected_id(), &"frag_fogo_ataque_1", "com os fragmentos")
	assert_true(socket.detail_text().begins_with("Ao acertar um golpe"), "e o efeito (CR06)")
	await _tap_ui(MenuInput.ACCEPT)
	var core := _player.survivor.weapon_core
	assert_eq(core.fragment_at(0).item_id(), &"frag_fogo_ataque_1", "o fragmento encaixa")
	assert_eq(backpack.count_of(&"frag_fogo_ataque_1"), 0, "e sai da mochila")
	assert_eq(socket.level(), SocketMenu.Level.SLOTS, "a tela volta aos encaixes")
	await _tap_ui(&"ui_down")
	await _tap_ui(MenuInput.ACCEPT)
	await _tap_ui(MenuInput.ACCEPT)
	assert_eq(core.combos().size(), 1, "Fogo ao lado de Ar combina")
	assert_true(Story.state.has_discovery(&"engaste_chamas_que_se_espalham"), "e vai ao catálogo")
	assert_eq(socket.feedback_text(), "Descoberta: Chamas que se espalham", "a tela diz que é novo")
	assert_true(_player.gear.stats.has_combo(FragmentCombo.Kind.SPREADING_FLAMES), "e vale já")
	await _tap_ui(&"ui_up")
	await _tap_ui(MenuInput.ACCEPT)
	assert_eq(socket.choice_list().selected_id(), SocketMenu.REMOVE, "num encaixe cheio, tirar")
	assert_eq(socket.choice_list().value_of(SocketMenu.REMOVE), "se desfaz", "com o custo (CR04)")
	await _tap_ui(MenuInput.BACK)
	assert_eq(socket.level(), SocketMenu.Level.SLOTS, "Voltar sobe um nível (UX06)")
	assert_true(core.fragment_at(0) != null, "sem mudar nada")
	await _tap_ui(MenuInput.BACK)
	await frames(3)
	assert_false(socket.is_open(), "e Voltar de novo fecha")
	await frames(30)
	assert_true(
		_hud.notice_texts().has("Descoberta: Chamas que se espalham"), "o aviso da descoberta"
	)


func test_fire_burns_and_spreads_to_neighbors() -> void:
	var core := _player.survivor.weapon_core
	core.insert(0, Fragment.new(FIRE, PASSIVE, 2))
	var target := _field.spawn(_dummy(100.0), START + Vector2(1.8, 0.0))
	# Perto do alvo, mas fora do alcance do golpe: só as chamas que se espalham o pegam.
	var neighbor := _field.spawn(_dummy(100.0), START + Vector2(2.8, 1.4))
	aim_with_stick(_player, Vector2.RIGHT)
	await tap(InputScheme.ATTACK)
	await frames(4)
	assert_almost(target.brain.health.current, 80.0, "o golpe tira 20")
	assert_true(target.ailments.is_burning(), "e queima o alvo")
	assert_false(neighbor.ailments.is_burning(), "sem Ar, o vizinho não queima")
	await frames(200)
	assert_almost(target.brain.health.current, 68.0, "4 por segundo por 3 s", 0.2)
	core.insert(1, Fragment.new(EvolutionType.Kind.AIR, PASSIVE, 1))
	await frames(30)
	await tap(InputScheme.ATTACK)
	await frames(4)
	assert_true(neighbor.ailments.is_burning(), "com Fogo ao lado de Ar, as chamas se espalham")


func test_passives_change_the_protagonist() -> void:
	var core := _player.survivor.weapon_core
	core.insert(0, Fragment.new(EvolutionType.Kind.STRENGTH, PASSIVE, 2))
	core.insert(1, Fragment.new(EvolutionType.Kind.VIGOR, PASSIVE, 2))
	var dummy := _field.spawn(_dummy(100.0), START + Vector2(1.8, 0.0))
	aim_with_stick(_player, Vector2.RIGHT)
	await tap(InputScheme.ATTACK)
	await frames(4)
	assert_almost(dummy.brain.health.current, 77.6, "Força: +12% de dano")
	await frames(40)
	_player.take_hit(enemy_hit(20.0))
	assert_almost(_player.health.current, 82.0, "Vigor: -10% de dano recebido")
	core.remove(0)
	core.remove(1)
	core.insert(0, Fragment.new(EvolutionType.Kind.SPEED, PASSIVE, 2))
	press(InputScheme.MOVE_LEFT)
	await frames(60)
	assert_almost(_player.speed_m(), 6.0 * 1.08, "Velocidade: +8% de movimento", 0.05)


func test_energy_pulse_stuns_when_hurt() -> void:
	_player.survivor.weapon_core.insert(0, Fragment.new(EvolutionType.Kind.ENERGY, 2, 1))
	var near := _field.spawn(_dummy(100.0), START + Vector2(1.5, 0.0))
	var far := _field.spawn(_dummy(100.0), START + Vector2(6.0, 0.0))
	var pulses: Array[int] = []
	_player.gear_pulsed.connect(func(kind: int) -> void: pulses.append(kind))
	await frames(2)
	_player.take_hit(enemy_hit(10.0))
	assert_true(near.ailments.is_stunned(), "ser atingido atordoa quem está perto")
	assert_false(far.ailments.is_stunned(), "e só quem está perto")
	assert_eq(pulses, [EvolutionType.Kind.ENERGY] as Array[int], "o pulso é avisado")
	await frames(40)
	_player.take_hit(enemy_hit(10.0))
	assert_eq(pulses.size(), 1, "e espera o tempo dele para disparar de novo")


func _dummy(health: float) -> InfectedData:
	var data := InfectedData.new()
	data.max_health = health
	data.wander_speed = 0.0
	data.chase_speed = 0.01
	data.vision_range = 0.01
	data.sense_radius = 0.0
	return data


func _tap_ui(action: StringName) -> void:
	await tap(action)
	await frames(1)
