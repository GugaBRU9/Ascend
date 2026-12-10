extends TestCase
## CB07: a recarga de cada espaço de habilidade e a Disparada.

var _runtime: AbilityRuntime


func before_each() -> void:
	_runtime = AbilityRuntime.new()


func test_cooldowns_count_down() -> void:
	assert_true(_runtime.is_ready(0), "começa pronta")
	_runtime.start_cooldown(0, 10.0)
	assert_false(_runtime.is_ready(0), "depois de usar, recarrega")
	assert_true(_runtime.is_ready(1), "o outro espaço segue pronto")
	assert_almost(_runtime.cooldown_ratio(0), 1.0, "a recarga começa cheia")
	_runtime.tick(4.0)
	assert_almost(_runtime.cooldown_ratio(0), 0.6, "e vai baixando")
	assert_almost(_runtime.cooldown_left(0), 6.0, "faltam 6 s")
	_runtime.tick(7.0)
	assert_true(_runtime.is_ready(0), "e fica pronta de novo")
	assert_false(_runtime.is_ready(5), "espaço inválido nunca está pronto")
	_runtime.start_cooldown(-1, 5.0)
	assert_almost(_runtime.cooldown_ratio(-1), 0.0, "e não guarda nada")


func test_dash_speeds_up_for_a_while() -> void:
	assert_almost(_runtime.move_scale(), 1.0, "sem Disparada, passo normal")
	_runtime.start_dash(0.35, 3.0)
	assert_true(_runtime.is_dashing(), "a Disparada começa")
	assert_almost(_runtime.move_scale(), 1.35, "com o passo mais rápido")
	_runtime.tick(3.1)
	assert_false(_runtime.is_dashing(), "e acaba no tempo dela")
	assert_almost(_runtime.move_scale(), 1.0, "o passo volta")
	_runtime.start_dash(0.35, 3.0)
	_runtime.start_cooldown(1, 5.0)
	_runtime.clear()
	assert_false(_runtime.is_dashing(), "recomeçar limpa a Disparada")
	assert_true(_runtime.is_ready(1), "e as recargas")
