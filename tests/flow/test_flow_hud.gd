extends FlowCase
## Fluxo da etapa 5, HUD: cada elemento só aparece quando é útil e some sozinho (UI01), o
## objetivo aparece ao mudar e ao segurar o botão de Personagem, com a seta até ele (UI02).
## Entrada simulada e física real.

const START := Vector2(10.0, 10.0)

var _player: Player
var _field: EnemyField
var _party: Party
var _hud: GameHud


func before_each() -> void:
	_player = spawn_player(START)
	_field = spawn_field(_player)
	_party = spawn_party(_player, _field)
	_hud = GameHud.new()
	_hud.player = _player
	_hud.enemy_field = _field
	_hud.party = _party
	world.add_child(_hud)


func test_screen_is_clean_out_of_combat() -> void:
	_party.add_companion(companion_data(CAIO_PATH), START + Vector2(1.5, 0.0))
	_field.spawn(_blind(), START + Vector2(6.0, 0.0))
	await frames(30)
	assert_false(_hud.is_health_shown(), "com a vida cheia, a barra de vida não aparece (UI01)")
	assert_false(_hud.is_dodge_shown(), "nem as cargas da esquiva")
	assert_false(_hud.is_weapon_shown(), "nem a arma")
	assert_eq(_hud.companions_shown().size(), 0, "nem os companheiros, que estão bem")
	assert_eq(_hud.threat_count(), 0, "nem alerta: o infectado não persegue ninguém")
	assert_eq(_hud.objective_text(), "", "nem objetivo")
	assert_eq(_hud.notice_texts().size(), 0, "nem avisos")


func test_health_shows_on_damage_and_hides_after() -> void:
	await frames(5)
	_player.take_hit(enemy_hit(10.0))
	await frames(5)
	assert_true(_hud.is_health_shown(), "levar um golpe mostra a vida")
	assert_true(_hud.is_dodge_shown(), "e conta como combate: as cargas da esquiva aparecem")
	assert_true(_hud.is_weapon_shown(), "e a arma em uso")
	assert_eq(_hud.weapon_text(), "Pé de cabra", "com o nome dela")
	await frames(250)
	assert_true(_hud.is_dodge_shown(), "logo depois do combate, as cargas ainda ficam")
	await frames(120)
	assert_false(
		_hud.is_dodge_shown(), "4 s sem golpes e mais 2, o combate acaba e as cargas somem"
	)
	assert_false(_hud.is_weapon_shown(), "a arma também")
	assert_true(_hud.is_health_shown(), "a vida fica mais um pouco")
	await frames(190)
	assert_false(_hud.is_health_shown(), "e some 3 s depois")


func test_low_health_keeps_the_bar_on_screen() -> void:
	await frames(5)
	_player.take_hit(enemy_hit(60.0))
	await frames(600)
	assert_true(_hud.is_health_shown(), "abaixo de 50%, a vida não some")
	assert_false(_hud.is_dodge_shown(), "mesmo fora de combate")


func test_hunters_mean_combat_and_off_screen_ones_raise_an_alert() -> void:
	var screen_m := tree.root.get_visible_rect().size / GameConfig.PX_PER_M
	var near := _field.spawn(_rooted(), START + Vector2(4.0, 0.0))
	var far := _field.spawn(_rooted(), Vector2(screen_m.x + 6.0, START.y))
	await frames(10)
	assert_false(_hud.is_dodge_shown(), "antes de alguém perseguir, não há combate")
	near.take_hit(enemy_hit(1.0, START))
	await frames(10)
	assert_true(_hud.is_dodge_shown(), "um infectado perseguindo começa o combate")
	assert_true(_hud.is_health_shown(), "que mostra a vida mesmo cheia")
	assert_eq(_hud.threat_count(), 0, "ele está na tela: sem alerta")
	far.take_hit(enemy_hit(1.0, START))
	await frames(10)
	assert_eq(_hud.threat_count(), 1, "o que persegue de fora da tela ganha uma seta na borda")
	_field.release(far)
	_field.release(near)
	await frames(10)
	assert_eq(_hud.threat_count(), 0, "sem ele, a seta some")
	assert_true(_hud.is_dodge_shown(), "os painéis do combate ficam um pouco, sem piscar")
	await frames(130)
	assert_false(_hud.is_dodge_shown(), "e o combate acaba")


func test_companion_icons_only_show_for_the_hurt_and_the_fallen() -> void:
	var caio := _party.add_companion(companion_data(CAIO_PATH), START + Vector2(1.5, 0.0))
	var lia := _party.add_companion(companion_data(LIA_PATH), START + Vector2(-1.5, 0.0))
	await frames(10)
	caio.take_hit(enemy_hit(10.0))
	await frames(5)
	assert_eq(_hud.companions_shown(), PackedStringArray(["Caio"]), "só quem levou o golpe")
	await frames(200)
	assert_eq(_hud.companions_shown().size(), 0, "3 s depois o ícone some: ele está bem")
	lia.take_hit(enemy_hit(999.0))
	await frames(400)
	assert_eq(_hud.companions_shown(), PackedStringArray(["Lia"]), "quem caiu fica na tela")
	lia.revive()
	await frames(5)
	assert_eq(_hud.companions_shown(), PackedStringArray(["Lia"]), "ao levantar, ainda aparece")
	# Quem acabou de levantar não leva golpe por um instante; o teste espera isso passar.
	await frames(40)
	assert_true(lia.take_hit(enemy_hit(5.0)), "depois, um golpe a deixa abaixo da metade")
	await frames(400)
	assert_eq(
		_hud.companions_shown(),
		PackedStringArray(["Lia"]),
		"e com menos da metade da vida o ícone não some"
	)


func test_objective_shows_for_four_seconds_when_it_changes() -> void:
	await frames(5)
	Story.set_objective(Objective.new(&"um", "Fale com o Caio."))
	await frames(5)
	assert_eq(_hud.objective_text(), "Fale com o Caio.", "o objetivo novo aparece")
	assert_false(_hud.is_objective_arrow_shown(), "sem seta: ninguém pediu")
	await frames(230)
	assert_eq(_hud.objective_text(), "Fale com o Caio.", "ainda aos 3,9 s")
	await frames(15)
	assert_eq(_hud.objective_text(), "", "e some aos 4 s (UI01)")
	Story.set_objective(Objective.new(&"dois", "Ligue o alarme do carro."))
	await frames(5)
	assert_eq(_hud.objective_text(), "Ligue o alarme do carro.", "trocar mostra o novo")
	Story.set_objective(null)
	await frames(5)
	assert_eq(_hud.objective_text(), "", "sem objetivo, nada aparece")


func test_holding_character_shows_objective_and_arrow() -> void:
	var menus := _spawn_menus()
	Story.set_objective(Objective.new(&"carro", "Ligue o alarme.").at(START + Vector2(12.0, 0.0)))
	await frames(260)
	assert_eq(_hud.objective_text(), "", "o objetivo já saiu da tela")
	press(InputScheme.CHARACTER)
	await frames(40)
	assert_eq(_hud.objective_text(), "Ligue o alarme.", "segurar Personagem mostra o objetivo")
	assert_true(_hud.is_objective_arrow_shown(), "e a seta na direção dele (UI02)")
	assert_false(menus.is_any_open(), "sem abrir o menu")
	release(InputScheme.CHARACTER)
	await frames(100)
	assert_false(menus.is_any_open(), "soltar depois de segurar também não abre")
	assert_true(_hud.is_objective_arrow_shown(), "a seta fica mais um pouco")
	await frames(100)
	assert_false(_hud.is_objective_arrow_shown(), "e some 3 s depois de soltar")
	assert_eq(_hud.objective_text(), "", "junto com o texto")


func test_arrow_needs_a_place_that_is_not_here() -> void:
	_spawn_menus()
	Story.set_objective(Objective.new(&"sem_lugar", "Sobreviva."))
	press(InputScheme.CHARACTER)
	await frames(40)
	assert_eq(_hud.objective_text(), "Sobreviva.", "um objetivo sem lugar aparece")
	assert_false(_hud.is_objective_arrow_shown(), "mas sem seta")
	Story.set_objective(Objective.new(&"aqui", "Chegou.").at(START + Vector2(1.0, 0.0)))
	await frames(10)
	assert_false(_hud.is_objective_arrow_shown(), "nem com o lugar a menos de 2 m: já chegou")
	release(InputScheme.CHARACTER)
	await frames(5)
	assert_true(_hud.objective_text() != "", "o texto continua")


func test_notices_show_three_at_a_time() -> void:
	await frames(5)
	for text: String in ["Item pego", "Descoberta nova", "Nível 2", "Outro item"]:
		Notices.post(text)
	await frames(5)
	assert_eq(
		_hud.notice_texts(),
		PackedStringArray(["Item pego", "Descoberta nova", "Nível 2"]),
		"no máximo 3 avisos ao mesmo tempo (UI01)"
	)
	await frames(190)
	assert_eq(_hud.notice_texts(), PackedStringArray(["Outro item"]), "o quarto entra depois")
	await frames(190)
	assert_eq(_hud.notice_texts().size(), 0, "e cada um some em 3 s")


func test_a_long_notice_wraps_instead_of_being_cut() -> void:
	await frames(5)
	var tip := "Cada mochila tem espaço limitado. Passe itens para o Caio e a Lia."
	Notices.post(tip)
	await frames(3)
	assert_eq(_hud.notice_texts(), PackedStringArray([tip]), "a dica inteira, sem corte")
	var label := _notice_label(tip)
	assert_true(label != null, "o aviso aparece na tela")
	if label == null:
		return
	assert_true(label.size.x <= HudNotices.MAX_WIDTH_PX + 1.0, "não passa da largura máxima")
	assert_true(label.get_line_count() >= 2, "quebra em mais de uma linha")
	Notices.post("Nível 2")
	await frames(3)
	var short := _notice_label("Nível 2")
	assert_true(short.size.x < HudNotices.MAX_WIDTH_PX * 0.5, "um aviso curto tem fundo curto")


func _notice_label(text: String) -> Label:
	for node: Node in _hud.find_children("*", "Label", true, false):
		var label := node as Label
		if label.text == text and label.is_visible_in_tree():
			return label
	return null


func _spawn_menus() -> GameMenus:
	var menus := GameMenus.new()
	menus.player = _player
	menus.party = _party
	world.add_child(menus)
	menus.objective_peek_requested.connect(_hud.peek_objective)
	return menus


# Um infectado parado, que não vê nem sente ninguém.
func _blind() -> InfectedData:
	var data := InfectedData.new()
	data.wander_speed = 0.0
	data.vision_range = 0.01
	data.sense_radius = 0.0
	return data


# Um infectado que não vê ninguém e quase não sai do lugar, mesmo perseguindo.
func _rooted() -> InfectedData:
	var data := _blind()
	data.max_health = 500.0
	data.chase_speed = 0.01
	return data
