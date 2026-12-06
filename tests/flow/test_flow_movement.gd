extends FlowCase
## Etapa 1 de ponta a ponta: entrada simulada, física da engine e o nó do protagonista.

const START := Vector2(10.0, 10.0)


func test_runs_at_six_meters_per_second() -> void:
	var player := spawn_player(START)
	press(InputScheme.MOVE_RIGHT)
	await frames(6)
	assert_almost(player.speed_m(), 6.0, "chega a 6 m/s em 6 quadros (MV01)", 0.01)
	await frames(54)
	# 0,35 m nos 6 quadros de aceleração e 5,4 m nos 54 quadros a 6 m/s.
	assert_almost(position_m(player).x - START.x, 5.75, "percorre 5,75 m em 1 s", 0.05)
	assert_almost(position_m(player).y, START.y, "não desvia para os lados", 0.01)


func test_stops_in_four_frames() -> void:
	var player := spawn_player(START)
	press(InputScheme.MOVE_RIGHT)
	await frames(20)
	release(InputScheme.MOVE_RIGHT)
	await frames(4)
	assert_almost(player.speed_m(), 0.0, "para em 4 quadros (MV01)", 0.01)


func test_reverses_in_three_frames() -> void:
	var player := spawn_player(START)
	press(InputScheme.MOVE_RIGHT)
	await frames(20)
	release(InputScheme.MOVE_RIGHT)
	press(InputScheme.MOVE_LEFT)
	await frames(3)
	assert_almost(player.velocity.x, -GameConfig.to_px(6.0), "inverte em 3 quadros (MV01)", 0.5)


func test_walk_and_crouch_speeds() -> void:
	var player := spawn_player(START)
	press(InputScheme.MOVE_DOWN)
	press(InputScheme.WALK)
	await frames(20)
	assert_almost(player.speed_m(), 3.0, "segurando Alt anda a 3 m/s (MV02)", 0.01)
	assert_eq(player.mode, MovementMode.Mode.WALK, "o modo é andar")
	release(InputScheme.WALK)
	await tap(InputScheme.CROUCH)
	await frames(20)
	assert_almost(player.speed_m(), 1.5, "agachado anda a 1,5 m/s (MV02)", 0.01)
	assert_true(player.is_crouching(), "agachar liga com um toque")
	await tap(InputScheme.CROUCH)
	await frames(20)
	assert_almost(player.speed_m(), 6.0, "outro toque desliga e volta a correr", 0.01)


func test_diagonal_is_not_faster() -> void:
	var player := spawn_player(START)
	press(InputScheme.MOVE_RIGHT)
	press(InputScheme.MOVE_DOWN)
	await frames(20)
	assert_almost(player.speed_m(), 6.0, "na diagonal a velocidade continua 6 m/s", 0.01)


func test_dodge_covers_three_meters() -> void:
	var player := spawn_player(START)
	press(InputScheme.MOVE_RIGHT)
	press(InputScheme.DODGE)
	await frames(1)
	release(InputScheme.DODGE)
	assert_eq(player.state, Player.State.DODGING, "a esquiva começa no quadro do aperto (MV05)")
	assert_true(player.is_invulnerable(), "invulnerável no começo da esquiva")
	assert_eq(player.dodge_charges(), 1, "gasta uma das 2 cargas")
	await frames(11)
	assert_false(player.is_invulnerable(), "vulnerável aos 0,20 s")
	await frames(3)
	assert_eq(player.state, Player.State.NORMAL, "a esquiva termina em 15 quadros")
	assert_almost(position_m(player).x - START.x, 3.0, "desloca 3 m em 0,25 s (MV03)", 0.02)


func test_dodge_without_direction_uses_the_last_one() -> void:
	var player := spawn_player(START)
	press(InputScheme.MOVE_UP)
	await frames(10)
	release(InputScheme.MOVE_UP)
	await frames(10)
	var before := position_m(player)
	await tap(InputScheme.DODGE)
	await frames(20)
	assert_true(position_m(player).y < before.y - 2.9, "esquiva para a última direção andada")


func test_buffered_dodge_chains_and_spends_both_charges() -> void:
	var player := spawn_player(START)
	press(InputScheme.MOVE_RIGHT)
	await tap(InputScheme.DODGE)
	await frames(9)
	# Aperto 5 quadros antes do fim da primeira esquiva: fica guardado (MV05).
	await tap(InputScheme.DODGE)
	await frames(4)
	assert_eq(player.state, Player.State.NORMAL, "a primeira esquiva acabou")
	await frames(1)
	assert_eq(player.state, Player.State.DODGING, "a esquiva guardada começa em seguida")
	await frames(15)
	assert_eq(player.dodge_charges(), 0, "as duas cargas foram gastas")
	assert_true(position_m(player).x - START.x > 5.9, "as duas esquivas somam 6 m")
	await tap(InputScheme.DODGE)
	await frames(2)
	assert_eq(player.state, Player.State.NORMAL, "sem carga, não esquiva")


func test_dodge_charges_come_back() -> void:
	var player := spawn_player(START)
	press(InputScheme.MOVE_RIGHT)
	await tap(InputScheme.DODGE)
	assert_eq(player.dodge_charges(), 1, "uma carga gasta")
	await frames(40)
	assert_eq(player.dodge_charges(), 1, "antes de 0,8 s a carga não voltou")
	await frames(10)
	assert_eq(player.dodge_charges(), 2, "depois de 0,8 s a carga volta (MV03)")


func test_wall_blocks_the_player() -> void:
	var player := spawn_player(START)
	add_wall(START + Vector2(3.0, 0.0), Vector2(1.0, 6.0))
	press(InputScheme.MOVE_RIGHT)
	await frames(90)
	assert_true(position_m(player).x < START.x + 2.5, "a parede segura o personagem")
	assert_true(position_m(player).x > START.x + 2.0, "o personagem encosta na parede")
	assert_eq(player.state, Player.State.NORMAL, "parede comum não é atravessada")


func test_dodge_does_not_cross_walls() -> void:
	var player := spawn_player(START)
	add_wall(START + Vector2(1.5, 0.0), Vector2(0.5, 6.0))
	press(InputScheme.MOVE_RIGHT)
	await tap(InputScheme.DODGE)
	await frames(30)
	assert_true(position_m(player).x < START.x + 1.25, "a esquiva não atravessa parede")


func test_running_vaults_a_low_obstacle() -> void:
	var player := spawn_player(START)
	add_obstacle(MovementTuning.Traversal.VAULT, START + Vector2(2.0, 0.0), Vector2(0.6, 4.0))
	press(InputScheme.MOVE_RIGHT)
	await frames(60)
	assert_true(position_m(player).x > START.x + 2.3, "correr contra a mureta pula por cima (MV08)")
	assert_eq(player.state, Player.State.NORMAL, "a travessia terminou")


func test_walking_does_not_vault() -> void:
	var player := spawn_player(START)
	add_obstacle(MovementTuning.Traversal.VAULT, START + Vector2(2.0, 0.0), Vector2(0.6, 4.0))
	press(InputScheme.MOVE_RIGHT)
	press(InputScheme.WALK)
	await frames(90)
	assert_true(position_m(player).x < START.x + 1.7, "andando, a mureta segura o personagem")


func test_crawls_under_a_low_passage_in_any_mode() -> void:
	var player := spawn_player(START)
	add_obstacle(MovementTuning.Traversal.CRAWL, START + Vector2(0.0, 2.0), Vector2(4.0, 0.8))
	press(InputScheme.MOVE_DOWN)
	press(InputScheme.WALK)
	await frames(100)
	assert_true(
		position_m(player).y > START.y + 2.4, "andar contra a passagem baixa passa por baixo"
	)


func test_climb_needs_the_direction_held() -> void:
	var player := spawn_player(START)
	add_obstacle(MovementTuning.Traversal.CLIMB, START + Vector2(1.0, 0.0), Vector2(0.8, 4.0))
	press(InputScheme.MOVE_RIGHT)
	await frames(20)
	assert_true(position_m(player).x < START.x + 0.6, "um toque rápido não escala")
	await frames(70)
	assert_true(position_m(player).x > START.x + 1.4, "segurar a direção contra a borda escala")


func test_blocked_exit_prevents_traversal() -> void:
	var player := spawn_player(START)
	add_obstacle(MovementTuning.Traversal.VAULT, START + Vector2(2.0, 0.0), Vector2(0.6, 4.0))
	add_wall(START + Vector2(2.8, 0.0), Vector2(1.0, 4.0))
	press(InputScheme.MOVE_RIGHT)
	await frames(90)
	assert_true(position_m(player).x < START.x + 1.7, "sem espaço do outro lado, não pula")
	assert_eq(player.state, Player.State.NORMAL, "o personagem não fica preso na travessia")


func test_camera_follows_and_looks_ahead() -> void:
	var player := spawn_player(START)
	var camera := FollowCamera.new()
	camera.target = player
	world.add_child(camera)
	assert_vector_almost(
		camera.global_position, player.global_position, "a câmera começa em cima do alvo", 0.5
	)
	press(InputScheme.MOVE_RIGHT)
	await frames(180)
	var lead_m := (camera.global_position.x - player.global_position.x) / GameConfig.PX_PER_M
	assert_true(lead_m > 1.2, "a câmera se adianta cerca de 1,5 m no movimento (MV11)")
	assert_true(lead_m <= 1.5, "o adiantamento não passa de 1,5 m")
	release(InputScheme.MOVE_RIGHT)
	await frames(180)
	assert_vector_almost(
		camera.global_position, player.global_position, "parado, a câmera volta ao alvo", 4.0
	)
