extends FlowCase
## Os limites de máquina dos requisitos: cada lugar carrega em até 5 s (CD11) e o jogo fica
## abaixo de 1 GB de memória (CD10), medidos no maior lugar com uma horda de 50.

const LOAD_LIMIT_MS: float = 5000.0
const MEMORY_LIMIT_MB: float = 1024.0
const HORDE_SIZE: int = 50
const BYTES_PER_MB: float = 1024.0 * 1024.0


func test_every_place_loads_within_five_seconds() -> void:
	var slowest := ""
	var slowest_ms := 0.0
	var total_ms := 0.0
	for place: StringName in Places.SCENES:
		var started := Time.get_ticks_usec()
		var level := _load_place(Places.path_of(place))
		var spent := float(Time.get_ticks_usec() - started) / 1000.0
		assert_true(level != null, "%s carrega" % place)
		if level == null:
			continue
		assert_true(spent < LOAD_LIMIT_MS, "%s carrega em até 5 s (%.0f ms)" % [place, spent])
		total_ms += spent
		if spent > slowest_ms:
			slowest = place
			slowest_ms = spent
		level.queue_free()
		await frames(2)
	print(
		(
			"CARREGAMENTO: %d lugares, média %.0f ms, mais lento %s com %.0f ms; limite %.0f ms."
			% [
				Places.SCENES.size(),
				total_ms / maxf(float(Places.SCENES.size()), 1.0),
				slowest,
				slowest_ms,
				LOAD_LIMIT_MS
			]
		)
	)


func test_memory_stays_under_one_gigabyte() -> void:
	var level := open_level(load(Places.path_of(&"bairro")) as PackedScene)
	await frames(2)
	var horde := level.enemies.spawn_horde(
		InfectedData.new(), level.player.position_m() + Vector2(30.0, 0.0), HORDE_SIZE, 4.0
	)
	await frames(60)
	var now_mb := OS.get_static_memory_usage() / BYTES_PER_MB
	var peak_mb := OS.get_static_memory_peak_usage() / BYTES_PER_MB
	print(
		(
			"MEMÓRIA: %.0f MB agora no bairro com %d infectados, pico %.0f MB desde o início dos "
			% [now_mb, horde.members.size(), peak_mb]
		),
		(
			"testes; %d objetos; limite %.0f MB."
			% [int(Performance.get_monitor(Performance.OBJECT_COUNT)), MEMORY_LIMIT_MB]
		)
	)
	assert_eq(horde.members.size(), HORDE_SIZE, "a horda inteira está em jogo")
	assert_true(peak_mb > 0.0, "a engine informa a memória usada")
	assert_true(peak_mb < MEMORY_LIMIT_MB, "o pico fica abaixo de 1 GB (CD10)")


# Carrega a cena do lugar do disco, sem a cópia guardada, e a põe no mundo: é o que a
# troca de lugar faz. Devolve `null` se a cena não abre.
func _load_place(path: String) -> Node:
	var scene := (
		ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	)
	if scene == null:
		return null
	var level := scene.instantiate()
	if level is GameLevel:
		(level as GameLevel).acts_on_travel = false
	world.add_child(level)
	return level
