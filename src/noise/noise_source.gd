class_name NoiseSource
extends Node2D
## Objeto do cenário que faz barulho de propósito, para distrair os infectados (SB03): um
## alarme de carro, uma buzina.
##
## Ao ser ligado, faz barulho em pulsos por alguns segundos. O protagonista o liga pela
## interação (`Interactable` filho, criado aqui).

signal activated
signal finished

## Raio do barulho, em metros. O padrão é o do alarme de carro (SB01).
@export var radius_m: float = 60.0
## Por quanto tempo o barulho continua, em segundos.
@export var duration: float = 6.0
## Intervalo entre dois pulsos de barulho, em segundos.
@export var pulse_interval: float = 0.5
@export var prompt: String = "Ligar o alarme"

## Por onde o barulho é avisado. Sem ele, o objeto não faz nada.
var bus: NoiseBus

var _time_left: float = 0.0
var _pulse_left: float = 0.0


func _ready() -> void:
	var interactable := Interactable.new()
	interactable.prompt = prompt
	interactable.interacted.connect(_on_interacted)
	add_child(interactable)
	set_physics_process(false)


func is_active() -> bool:
	return _time_left > 0.0


## Liga o barulho. Ligar de novo enquanto toca recomeça a contagem.
func activate() -> void:
	if bus == null:
		GameLog.warning("noise", "Fonte de barulho sem NoiseBus: nada foi avisado.")
		return
	_time_left = maxf(duration, 0.0)
	_pulse_left = 0.0
	set_physics_process(true)
	activated.emit()


## Só roda enquanto o barulho está ligado. O(1).
func _physics_process(delta: float) -> void:
	_pulse_left -= delta
	if _pulse_left <= 0.0:
		_pulse_left = maxf(pulse_interval, 0.05)
		bus.emit_noise(global_position / GameConfig.PX_PER_M, radius_m)
	_time_left -= delta
	if _time_left <= 0.0:
		set_physics_process(false)
		finished.emit()


func _on_interacted(_by: Player) -> void:
	activate()
