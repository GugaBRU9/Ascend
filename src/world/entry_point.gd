@tool
class_name EntryPoint
extends Marker2D
## Onde o grupo aparece ao chegar a um lugar por uma saída (`Exit`) ou ao começar nele.
## A entrada "inicio" é a de quem começa o lugar sem vir de outro.

const START: StringName = &"inicio"

@export var entry_id: StringName = START


## A posição, em metros.
func position_m() -> Vector2:
	return global_position / GameConfig.PX_PER_M
