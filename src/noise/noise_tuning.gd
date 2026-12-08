class_name NoiseTuning
extends Resource
## Raio do barulho de cada ação (SB01), em metros, e o ritmo dos passos.
##
## O barulho do golpe fica na arma (`WeaponData.noise_radius`).

@export var crouch_radius: float = 0.0
@export var walk_radius: float = 2.0
@export var run_radius: float = 8.0
@export var dodge_radius: float = 4.0
@export var door_break_radius: float = 12.0
@export var gunshot_radius: float = 40.0
@export var alarm_radius: float = 60.0
## Intervalo entre dois barulhos de passo, em segundos, enquanto o personagem se move.
@export var step_interval: float = 0.4
## Velocidade mínima, em m/s, para o movimento contar como passo.
@export var step_min_speed: float = 0.5


## Raio do barulho dos passos em um modo de movimento. O(1).
func movement_radius(mode: MovementMode.Mode) -> float:
	match mode:
		MovementMode.Mode.CROUCH:
			return crouch_radius
		MovementMode.Mode.WALK:
			return walk_radius
		_:
			return run_radius


## Até onde são ouvidos os passos de quem anda a `speed_m` m/s no modo `mode`: o raio do
## modo, ou zero abaixo de `step_min_speed`. O(1).
func step_radius(speed_m: float, mode: MovementMode.Mode) -> float:
	if speed_m < step_min_speed:
		return 0.0
	return movement_radius(mode)


## Devolve a lista de problemas encontrados nos valores; vazia quando está tudo certo.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	var radii := {
		"crouch_radius": crouch_radius,
		"walk_radius": walk_radius,
		"run_radius": run_radius,
		"dodge_radius": dodge_radius,
		"door_break_radius": door_break_radius,
		"gunshot_radius": gunshot_radius,
		"alarm_radius": alarm_radius,
		"step_min_speed": step_min_speed,
	}
	for field: String in radii:
		var value: float = radii[field]
		if value < 0.0:
			problems.append("%s não pode ser negativo" % field)
	if step_interval <= 0.0:
		problems.append("step_interval deve ser maior que zero")
	return problems
