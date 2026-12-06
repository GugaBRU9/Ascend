class_name NoiseSourceVisual
extends Node2D
## Mostra que uma fonte de barulho está ligada: a cada pulso, riscos piscam em volta dela.
##
## Sem áudio (RNF07), é assim que o jogador vê que o alarme está tocando, mesmo quando o
## anel do barulho (SB02) já saiu da tela. Só escuta os sinais do `NoiseSource` pai; nenhuma
## regra depende deste nó (RV02).

const RAYS: int = 10
const RAY_WIDTH: float = 3.0
## Tempo que os riscos de um pulso levam para sumir, em segundos.
const FLASH_TIME: float = 0.35

## Distâncias do centro em que cada risco começa e termina, em metros.
@export var inner_radius_m: float = 1.5
@export var outer_radius_m: float = 2.1

var _flash_left: float = 0.0


func _ready() -> void:
	set_process(false)
	var source := get_parent() as NoiseSource
	if source == null:
		GameLog.error("visual", "NoiseSourceVisual precisa ser filho direto de um NoiseSource.")
		return
	source.pulsed.connect(_on_pulsed)


## Verdadeiro enquanto os riscos de um pulso estão na tela.
func is_flashing() -> bool:
	return _flash_left > 0.0


## Só roda enquanto há risco na tela. O(1).
func _process(delta: float) -> void:
	_flash_left -= delta
	queue_redraw()
	if _flash_left <= 0.0:
		set_process(false)


func _draw() -> void:
	if _flash_left <= 0.0:
		return
	var color := Palette.NOISE
	color.a *= _flash_left / FLASH_TIME
	var inner := GameConfig.to_px(inner_radius_m)
	var outer := GameConfig.to_px(outer_radius_m)
	for ray: int in RAYS:
		var direction := Vector2.from_angle(TAU * float(ray) / float(RAYS))
		draw_line(direction * inner, direction * outer, color, RAY_WIDTH)


func _on_pulsed() -> void:
	_flash_left = FLASH_TIME
	set_process(true)
	queue_redraw()
