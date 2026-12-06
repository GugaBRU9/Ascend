extends TestCase
## SB04 e SB05: a vida só muda por dano, cura e ferimentos.

var _health: HealthModel


func before_each() -> void:
	_health = HealthModel.new(100.0)


func test_starts_full() -> void:
	assert_almost(_health.current, 100.0, "começa com a vida cheia")
	assert_almost(_health.ratio(), 1.0, "a fração começa em 1")
	assert_false(_health.is_dead(), "começa vivo")


func test_damage_reduces_health() -> void:
	assert_almost(_health.damage(30.0), 30.0, "devolve o dano aplicado")
	assert_almost(_health.current, 70.0, "a vida cai")


func test_damage_does_not_go_below_zero() -> void:
	assert_almost(_health.damage(250.0), 100.0, "só tira a vida que existe")
	assert_almost(_health.current, 0.0, "a vida para em zero")
	assert_true(_health.is_dead(), "com zero de vida, morreu")


func test_dead_takes_no_more_damage_and_does_not_heal() -> void:
	_health.damage(100.0)
	assert_almost(_health.damage(10.0), 0.0, "morto não recebe dano")
	assert_almost(_health.heal(50.0), 0.0, "morto não é curado")


func test_negative_amounts_are_ignored() -> void:
	assert_almost(_health.damage(-20.0), 0.0, "dano negativo não cura")
	_health.damage(40.0)
	assert_almost(_health.heal(-20.0), 0.0, "cura negativa não fere")
	assert_almost(_health.current, 60.0, "a vida não mudou")


func test_heal_stops_at_the_maximum() -> void:
	_health.damage(40.0)
	assert_almost(_health.heal(100.0), 40.0, "cura só o que falta")
	assert_almost(_health.current, 100.0, "não passa da vida máxima")


func test_wound_lowers_the_maximum() -> void:
	_health.max_health_scale = 0.9
	assert_almost(_health.max_health(), 90.0, "o arranhão tira 10% da vida máxima")
	assert_almost(_health.current, 90.0, "a vida atual acompanha o novo máximo")
	_health.max_health_scale = 1.0
	assert_almost(_health.current, 90.0, "tratar o ferimento não cura sozinho")
	_health.restore_full()
	assert_almost(_health.current, 100.0, "descansar devolve a vida cheia")
