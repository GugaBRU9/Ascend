class_name MovementMode
extends RefCounted
## Os três modos de movimento do MV02: correr (o padrão), andar e agachado.
##
## Cada modo tem uma velocidade e, a partir da etapa 3, um nível de barulho (SB01).

enum Mode { RUN, WALK, CROUCH }


## Decide o modo a partir da entrada. `stick_strength` vai de 0 a 1; o teclado sempre dá 1.
static func resolve(
	crouching: bool, walk_held: bool, stick_strength: float, tuning: MovementTuning
) -> Mode:
	if crouching:
		return Mode.CROUCH
	if walk_held:
		return Mode.WALK
	# Analógico pouco inclinado anda. Parado (0) não conta: o modo padrão é correr.
	if stick_strength > 0.0 and stick_strength < tuning.stick_walk_threshold:
		return Mode.WALK
	return Mode.RUN


## Velocidade máxima do modo, em m/s.
static func speed(mode: Mode, tuning: MovementTuning) -> float:
	match mode:
		Mode.CROUCH:
			return tuning.crouch_speed
		Mode.WALK:
			return tuning.walk_speed
		_:
			return tuning.run_speed


static func label(mode: Mode) -> String:
	match mode:
		Mode.CROUCH:
			return "agachado"
		Mode.WALK:
			return "andando"
		_:
			return "correndo"
