extends FlowCase
## Fluxo da etapa 8: a evolução (RF05, RF09, RF12 e CB07). A experiência sobe o nível com
## aviso; a aba Evolução investe pontos e equipa habilidades; Q e F usam as habilidades,
## que aparecem no HUD em combate; os pontos mudam o protagonista; tirar ponto só vale no
## ponto de descanso e custa experiência. Entrada simulada e física real.

const START := Vector2(20.0, 20.0)
const FIRE := EvolutionType.Kind.FIRE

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


func test_experience_raises_the_level_with_a_notice() -> void:
	assert_eq(_player.gain_experience(20), 1, "20 de experiência sobem um nível")
	assert_eq(_player.evolution.level, 2, "nível 2")
	await frames(2)
	assert_true(_hud.notice_texts().has("Nível 2: +2 pontos"), "o nível novo vira aviso (UI01)")


func test_the_tab_invests_and_equips() -> void:
	CharacterMenu.last_tab = CharacterMenu.Tab.EVOLUTION
	await tap(InputScheme.CHARACTER)
	await frames(3)
	var character := _menus.character
	var tab := character.evolution_tab()
	assert_true(character.is_open(), "Tab abre o Personagem")
	assert_eq(character.current_tab(), CharacterMenu.Tab.EVOLUTION, "na aba Evolução")
	assert_true(tab.header_text().begins_with("Nível 1 · Estágio 1"), "com nível e estágio")
	assert_true(tab.header_text().ends_with("3 pontos para distribuir"), "e os pontos")
	assert_eq(tab.list().selected_id(), &"tipo_velocidade", "a marca começa no primeiro tipo")
	assert_false(tab.detail_text().is_empty(), "e o efeito aparece ao marcar (UX05)")
	tab.list().select_id(&"tipo_fogo")
	await _tap_ui(MenuInput.ACCEPT)
	assert_eq(tab.level(), EvolutionTab.Level.ACTIONS, "confirmar abre as ações")
	assert_eq(character.level(), 2, "o segundo nível do menu, o último (UI05)")
	assert_eq(
		tab.action_list().value_of(EvolutionTab.REFUND),
		EvolutionTab.ONLY_AT_REST,
		"tirar ponto só num ponto de descanso"
	)
	for _point: int in 3:
		await _tap_ui(MenuInput.ACCEPT)
	assert_eq(_player.evolution.points_in(FIRE), 3, "três pontos em Fogo")
	assert_eq(tab.feedback_text(), "Fogo: 3 pontos", "a tela diz o que mudou")
	await _tap_ui(MenuInput.BACK)
	assert_eq(tab.level(), EvolutionTab.Level.LIST, "Voltar sobe um nível (UX06)")
	assert_true(character.is_open(), "sem fechar o menu")
	assert_eq(tab.list().value_of(&"hab_labareda"), "liberada", "a Labareda foi liberada")
	tab.list().select_id(&"hab_labareda")
	await _tap_ui(MenuInput.ACCEPT)
	await _tap_ui(MenuInput.ACCEPT)
	assert_eq(_player.evolution.equipped(0), &"labareda", "e vai para o primeiro espaço")
	await _tap_ui(MenuInput.BACK)
	assert_true(tab.list().value_of(&"hab_labareda").begins_with("em uso com"), "em uso")
	await _tap_ui(MenuInput.BACK)
	await frames(3)
	assert_false(character.is_open(), "Voltar fecha o menu")
	assert_true(_hud.notice_texts().has("Habilidade liberada: Labareda"), "com aviso")


func test_flame_burns_ahead_and_recharges() -> void:
	_unlock(FIRE, &"labareda", 0)
	var ahead := _field.spawn(_dummy(), START + Vector2(2.0, 0.0))
	var behind := _field.spawn(_dummy(), START + Vector2(-2.0, 0.0))
	var noises: Array[float] = []
	_player.noise_made.connect(func(_at: Vector2, radius: float) -> void: noises.append(radius))
	aim_with_stick(_player, Vector2.RIGHT)
	await frames(2)
	await tap(InputScheme.ABILITY_1)
	assert_true(ahead.ailments.is_burning(), "Q usa a Labareda: quem está à frente queima")
	assert_false(behind.ailments.is_burning(), "e quem está atrás, não")
	assert_true(noises.has(6.0), "ela faz barulho (SB01)")
	assert_false(_player.abilities.is_ready(0), "e começa a recarregar (CB07)")
	assert_false(_player.cast_ability(0), "recarregando, não sai de novo")
	assert_false(_player.cast_ability(1), "o espaço vazio não faz nada")
	await frames(5)
	assert_true(_hud.is_abilities_shown(), "em combate, as habilidades aparecem no HUD")
	assert_eq(_hud.ability_letters()[0], EvolutionType.glyph(FIRE), "com a letra do tipo")


func test_points_change_the_protagonist() -> void:
	_player.gain_experience(20)
	for _point: int in 3:
		_player.evolution.invest(EvolutionType.Kind.STRENGTH)
	_player.evolution.invest(EvolutionType.Kind.VIGOR)
	_player.evolution.invest(EvolutionType.Kind.VIGOR)
	var health := _player.health.max_health()
	assert_almost(health, 100.0 + 60.0 * 2.0 / 7.0, "Vigor: mais vida máxima", 0.01)
	var dummy := _field.spawn(_dummy(), START + Vector2(1.8, 0.0))
	aim_with_stick(_player, Vector2.RIGHT)
	await frames(2)
	await tap(InputScheme.ATTACK)
	await frames(20)
	var damage := 20.0 * (1.0 + 0.5 * 3.0 / 8.0)
	assert_almost(dummy.brain.health.current, 100.0 - damage, "Força: golpe mais forte", 0.01)


func test_respec_at_the_notebook_costs_experience() -> void:
	_player.evolution.invest(FIRE)
	assert_true(_menus.open_respec(), "o ponto de descanso abre a Evolução para redistribuir")
	await frames(3)
	var tab := _menus.character.evolution_tab()
	tab.list().select_id(&"tipo_fogo")
	await _tap_ui(MenuInput.ACCEPT)
	assert_eq(tab.action_list().value_of(EvolutionTab.REFUND), "custa 3 de experiência", "")
	tab.action_list().select_id(EvolutionTab.REFUND)
	await _tap_ui(MenuInput.ACCEPT)
	assert_eq(
		tab.feedback_text(),
		EvolutionState.NOT_ENOUGH_XP % [3, 0],
		"sem experiência, não tira (RF05.1)"
	)
	_player.gain_experience(10)
	await _tap_ui(MenuInput.ACCEPT)
	assert_eq(_player.evolution.points_in(FIRE), 0, "com experiência, tira")
	assert_eq(_player.evolution.xp, 7, "pagando 3")
	assert_true(tab.feedback_text().ends_with("(−3 de experiência)"), "e a tela diz o custo")
	await _tap_ui(MenuInput.BACK)
	await _tap_ui(MenuInput.BACK)
	await frames(3)
	assert_false(_menus.character.respec_allowed, "fechar desliga a redistribuição")
	_player.evolution.invest(FIRE)
	CharacterMenu.last_tab = CharacterMenu.Tab.EVOLUTION
	await tap(InputScheme.CHARACTER)
	await frames(3)
	tab.list().select_id(&"tipo_fogo")
	await _tap_ui(MenuInput.ACCEPT)
	assert_false(_enabled(tab.action_list(), EvolutionTab.REFUND), "pelo Tab, tirar fica apagado")


func test_tremor_knocks_down_and_dash_speeds_up() -> void:
	_player.gain_experience(73)
	_unlock(EvolutionType.Kind.EARTH, &"tremor", 0)
	_unlock(EvolutionType.Kind.SPEED, &"disparada", 1)
	var near := _field.spawn(_dummy(), START + Vector2(1.5, 0.0))
	var far := _field.spawn(_dummy(), START + Vector2(5.0, 0.0))
	await frames(2)
	await tap(InputScheme.ABILITY_1)
	assert_true(near.brain.is_downed(), "o Tremor derruba quem está perto")
	assert_false(far.brain.is_downed(), "e só quem está perto")
	await tap(InputScheme.ABILITY_2)
	assert_true(_player.abilities.is_dashing(), "F usa a Disparada")
	press(InputScheme.MOVE_UP)
	await frames(40)
	release(InputScheme.MOVE_UP)
	var faster := _player.tuning.run_speed * 1.25
	assert_true(_player.speed_m() > faster, "com o passo bem mais rápido")


func _unlock(kind: int, ability: StringName, slot: int) -> void:
	for _point: int in _player.evolution.tuning.ability_unlock_points:
		_player.evolution.invest(kind)
	_player.evolution.equip(slot, ability)


func _enabled(list: MenuList, id: StringName) -> bool:
	for index: int in list.size():
		if list.item_at(index).id == id:
			return list.item_at(index).enabled
	return false


func _dummy() -> InfectedData:
	var data := InfectedData.new()
	data.max_health = 100.0
	data.wander_speed = 0.0
	data.chase_speed = 0.01
	data.vision_range = 0.01
	data.sense_radius = 0.0
	return data


func _tap_ui(action: StringName) -> void:
	await tap(action)
	await frames(1)
