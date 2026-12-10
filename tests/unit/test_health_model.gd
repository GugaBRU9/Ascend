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


func test_revive_brings_back_with_part_of_the_health() -> void:
	assert_false(_health.revive(0.5), "quem ainda tem vida não é levantado")
	assert_almost(_health.current, 100.0, "e a vida não muda")
	_health.damage(100.0)
	assert_true(_health.revive(0.5), "sem vida, é levantado (CB08)")
	assert_almost(_health.current, 50.0, "volta com a parte pedida da vida máxima")
	assert_false(_health.is_dead(), "e está vivo de novo")
	assert_almost(_health.damage(10.0), 10.0, "depois de levantado, volta a receber dano")


func test_bonus_max_health_raises_both() -> void:
	_health.damage(30.0)
	_health.bonus_max_health = 20.0
	assert_almost(_health.max_health(), 120.0, "o Vigor aumenta a vida máxima")
	assert_almost(_health.current, 90.0, "e a vida atual sobe o mesmo tanto")
	_health.bonus_max_health = 0.0
	assert_almost(_health.max_health(), 100.0, "ao tirar, a máxima volta")
	assert_almost(_health.current, 90.0, "e a atual só é cortada se passar da máxima")
	_health.bonus_max_health = -50.0
	assert_almost(_health.bonus_max_health, 0.0, "bônus negativo vira zero")


func test_food_heals_slowly_and_stops_at_the_maximum() -> void:
	var health := HealthModel.new(100.0)
	health.damage(30.0)
	assert_eq(health.heal_slowly(25.0), 25.0, "cabe toda a dose")
	assert_eq(health.heal_slowly(25.0), 5.0, "a segunda só até a máxima, contando a primeira")
	assert_eq(health.current, 70.0, "nada entra na hora")
	health.tick(HealthModel.DIGEST_SECONDS / 2.0)
	assert_almost(health.current, 85.0, "metade do tempo, metade da cura", 0.01)
	health.tick(HealthModel.DIGEST_SECONDS * 2.0)
	assert_eq(health.current, 100.0, "no fim, a vida cheia")
	assert_eq(health.digesting(), 0.0, "e nada mais para entrar")


func test_food_does_not_heal_the_dead() -> void:
	var health := HealthModel.new(50.0)
	health.heal_slowly(10.0)
	health.damage(50.0)
	health.damage(10.0)
	assert_eq(health.tick(1.0), 0.0, "quem morreu não cura")
	assert_eq(health.digesting(), 0.0, "e perde o resto")
	assert_eq(health.heal_slowly(10.0), 0.0, "nem começa a curar")
