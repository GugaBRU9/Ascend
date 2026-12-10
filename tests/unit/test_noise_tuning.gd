extends TestCase
## SB01: o raio do barulho de cada ação.


func test_radii_follow_the_requirements_table() -> void:
	var noise := NoiseTuning.new()
	assert_almost(noise.crouch_radius, 0.0, "agachado: 0 m")
	assert_almost(noise.walk_radius, 2.0, "andar: 2 m")
	assert_almost(noise.dodge_radius, 4.0, "esquiva: 4 m")
	assert_almost(WeaponData.new().noise_radius, 5.0, "golpe: 5 m")
	assert_almost(noise.run_radius, 8.0, "correr: 8 m")
	assert_almost(noise.door_break_radius, 12.0, "arrombar uma porta: 12 m")
	assert_almost(noise.gunshot_radius, 40.0, "tiro: 40 m")
	assert_almost(noise.alarm_radius, 60.0, "alarme de carro ou buzina: 60 m")


func test_each_movement_mode_has_its_noise() -> void:
	var noise := NoiseTuning.new()
	assert_almost(noise.movement_radius(MovementMode.Mode.RUN), 8.0, "correr faz mais barulho")
	assert_almost(noise.movement_radius(MovementMode.Mode.WALK), 2.0, "andar faz pouco")
	assert_almost(noise.movement_radius(MovementMode.Mode.CROUCH), 0.0, "agachado é silencioso")


func test_invalid_values_are_reported() -> void:
	var noise := NoiseTuning.new()
	assert_true(noise.validate().is_empty(), "os valores padrão não têm problemas")
	noise.run_radius = -1.0
	noise.step_interval = 0.0
	assert_eq(noise.validate().size(), 2, "raio negativo e intervalo zerado são apontados")
