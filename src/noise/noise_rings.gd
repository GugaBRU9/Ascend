class_name NoiseRings
extends Node2D
## Mostra cada barulho na tela (SB02): um anel se abre a partir da origem, até o raio.
##
## Como o jogo não tem áudio (RNF07), este é o único jeito de o jogador saber até onde foi
## ouvido. Os anéis ficam numa lista de tamanho fixo, reaproveitada (CD07), e são
## desenhados todos por este nó.

const CAPACITY: int = 24
## Velocidade média com que um anel se abre, em m/s. Um barulho maior fica mais tempo na
## tela, para dar para ver o anel passar.
const RING_SPEED: float = 40.0
## Limites do tempo que um anel leva para abrir e sumir, em segundos.
const RING_TIME_MIN: float = 0.5
const RING_TIME_MAX: float = 1.5
const RING_WIDTH: float = 2.0
const RING_POINTS: int = 64

var _origins: PackedVector2Array = PackedVector2Array()
var _radii: PackedFloat32Array = PackedFloat32Array()
var _durations: PackedFloat32Array = PackedFloat32Array()
## Tempo que falta para cada anel sumir. Zero ou menos: a posição está livre.
var _left: PackedFloat32Array = PackedFloat32Array()
var _next: int = 0
var _active: int = 0


func _init() -> void:
	_origins.resize(CAPACITY)
	_radii.resize(CAPACITY)
	_durations.resize(CAPACITY)
	_durations.fill(RING_TIME_MIN)
	_left.resize(CAPACITY)
	set_process(false)


## Passa a mostrar os barulhos de `bus`, menos os passos (ver `NoiseBus.noise_shown`).
func listen_to(bus: NoiseBus) -> void:
	bus.noise_shown.connect(add_ring)


## Número de anéis visíveis agora.
func active_count() -> int:
	return _active


## Tempo que o anel de um barulho de `radius_m` metros fica na tela, em segundos. O(1).
static func ring_time(radius_m: float) -> float:
	return clampf(radius_m / RING_SPEED, RING_TIME_MIN, RING_TIME_MAX)


## Abre um anel em `origin_m` com `radius_m` metros. Com a lista cheia, o anel mais antigo
## dá lugar ao novo. O(1).
func add_ring(origin_m: Vector2, radius_m: float) -> void:
	if radius_m <= 0.0:
		return
	if _left[_next] <= 0.0:
		_active += 1
	_origins[_next] = origin_m * GameConfig.PX_PER_M
	_radii[_next] = GameConfig.to_px(radius_m)
	_durations[_next] = ring_time(radius_m)
	_left[_next] = _durations[_next]
	_next = (_next + 1) % CAPACITY
	set_process(true)
	queue_redraw()


## Envelhece os anéis e pede o redesenho. O(c), com c a capacidade fixa (24). Fica
## desligado quando não há anel nenhum.
func _process(delta: float) -> void:
	_active = 0
	for index: int in CAPACITY:
		if _left[index] <= 0.0:
			continue
		_left[index] -= delta
		if _left[index] > 0.0:
			_active += 1
	queue_redraw()
	if _active == 0:
		set_process(false)


func _draw() -> void:
	for index: int in CAPACITY:
		if _left[index] <= 0.0:
			continue
		var progress := 1.0 - _left[index] / _durations[index]
		# Abre rápido no começo e desacelera ao chegar no raio.
		var opening := 1.0 - (1.0 - progress) * (1.0 - progress)
		var color := Palette.NOISE
		color.a *= 1.0 - progress
		draw_arc(_origins[index], _radii[index] * opening, 0.0, TAU, RING_POINTS, color, RING_WIDTH)
