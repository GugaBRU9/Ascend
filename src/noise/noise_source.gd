class_name NoiseSource
extends Node2D
## Objeto do cenário que faz barulho de propósito, para distrair os infectados (SB03): um
## alarme de carro, uma buzina.
##
## Ao ser ligado, faz barulho em pulsos por alguns segundos. Os infectados ouvem todos os
## pulsos; a tela mostra o anel e o pisca só de tempos em tempos (`ring_interval`), para
## não encher a tela de anéis. O protagonista o liga pela
## interação (`Interactable` filho, criado aqui).

signal activated
## Emitido a cada pulso que aparece na tela (anel e pisca), enquanto está ligado.
signal pulsed
signal finished

## Raio do barulho, em metros. O padrão é o do alarme de carro (SB01).
@export var radius_m: float = 60.0
## Por quanto tempo o barulho continua, em segundos.
@export var duration: float = 6.0
## Intervalo entre dois pulsos de barulho, em segundos.
@export var pulse_interval: float = 0.5
## Intervalo mínimo entre dois anéis na tela, em segundos. Os pulsos no meio só são ouvidos.
@export var ring_interval: float = 2.0
@export var prompt: String = "Ligar o alarme"
## Distância do centro, em metros, até onde dá para ligar.
@export var reach_m: float = 1.8

## Por onde o barulho é avisado. Sem ele, o objeto não faz nada.
var bus: NoiseBus
## A interação que liga o barulho; desligada, o jogador não consegue ligar.
var interactable: Interactable

var _time_left: float = 0.0
var _pulse_left: float = 0.0
var _ring_left: float = 0.0


func _ready() -> void:
	interactable = Interactable.new()
	interactable.prompt = prompt
	interactable.reach_m = reach_m
	interactable.interacted.connect(_on_interacted)
	add_child(interactable)
	set_physics_process(false)


func is_active() -> bool:
	return _time_left > 0.0


## Liga o barulho. Ligar de novo enquanto toca recomeça a contagem.
func activate() -> void:
	if not is_instance_valid(bus):
		GameLog.warning("noise", "Fonte de barulho sem NoiseBus: nada foi avisado.")
		return
	if not is_active():
		_ring_left = 0.0
	_time_left = maxf(duration, 0.0)
	_pulse_left = 0.0
	set_physics_process(true)
	activated.emit()


## Só roda enquanto o barulho está ligado. O(1).
func _physics_process(delta: float) -> void:
	if not is_instance_valid(bus):
		# O ponto de avisos saiu de cena antes da fonte: não há para quem avisar.
		GameLog.warning("noise", "Fonte de barulho perdeu o NoiseBus e foi desligada.")
		_time_left = 0.0
		set_physics_process(false)
		finished.emit()
		return
	_pulse_left -= delta
	_ring_left -= delta
	if _pulse_left <= 0.0:
		_pulse_left = maxf(pulse_interval, 0.05)
		var origin_m := global_position / GameConfig.PX_PER_M
		if _ring_left <= 0.0:
			_ring_left = ring_interval
			bus.emit_noise(origin_m, radius_m)
			pulsed.emit()
		else:
			bus.emit_steps(origin_m, radius_m)
	_time_left -= delta
	if _time_left <= 0.0:
		set_physics_process(false)
		finished.emit()


func _on_interacted(_by: Player) -> void:
	activate()
