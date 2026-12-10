class_name MovementTuning
extends Resource
## Valores de ajuste da movimentação (MV01 a MV12), em metros, segundos e graus.
##
## São os valores iniciais do documento de requisitos; o ajuste final é feito jogando.
## Por ser um Resource, dá para salvar variações em arquivos `.tres` e trocar no editor.

## Formas de atravessar o cenário sem botão extra (MV08).
enum Traversal { VAULT, CRAWL, CLIMB }

@export_group("Velocidades (MV02)")
@export var run_speed: float = 6.0
@export var walk_speed: float = 3.0
@export var crouch_speed: float = 1.5
## Inclinação do analógico abaixo da qual o personagem anda em vez de correr.
@export_range(0.0, 1.0) var stick_walk_threshold: float = 0.7

@export_group("Resposta (MV01)")
## Tempo para sair do zero e chegar à velocidade de corrida.
@export var accel_time: float = 0.1
## Tempo para parar a partir da velocidade de corrida (4 quadros a 60 FPS).
@export var stop_time: float = 4.0 / 60.0
## Tempo para inverter a direção em plena corrida.
@export var reverse_time: float = 0.05

@export_group("Esquiva (MV03)")
@export var dodge_distance: float = 3.0
@export var dodge_duration: float = 0.25
@export var dodge_invulnerability: float = 0.15
@export var dodge_charges: int = 2
@export var dodge_recharge_time: float = 0.8

@export_group("Entrada (MV05)")
@export var input_buffer_window: float = 0.15

@export_group("Travessia (MV08)")
## Quanto a direção apertada precisa apontar para o obstáculo (1 = de frente).
@export_range(0.0, 1.0) var traversal_alignment: float = 0.7
@export var vault_hold_time: float = 0.1
@export var vault_duration: float = 0.25
@export var crawl_hold_time: float = 0.1
@export var crawl_duration: float = 0.5
@export var climb_hold_time: float = 0.3
@export var climb_duration: float = 0.6

@export_group("Empurrar móveis (MV09)")
## Velocidade de quem empurra sozinho um móvel pesado.
@export var push_speed: float = 1.0
## Quanto cada companheiro por perto soma à velocidade de empurrar.
@export var push_help_speed: float = 0.25

@export_group("Mira no controle (MV12)")
@export var aim_assist_range: float = 6.0
@export var aim_assist_cone_degrees: float = 30.0
@export var aim_assist_max_correction_degrees: float = 12.0


## Devolve a lista de problemas encontrados nos valores; vazia quando está tudo certo.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	var positives := {
		"run_speed": run_speed,
		"walk_speed": walk_speed,
		"crouch_speed": crouch_speed,
		"accel_time": accel_time,
		"stop_time": stop_time,
		"reverse_time": reverse_time,
		"dodge_distance": dodge_distance,
		"dodge_duration": dodge_duration,
		"dodge_recharge_time": dodge_recharge_time,
		"vault_duration": vault_duration,
		"crawl_duration": crawl_duration,
		"climb_duration": climb_duration,
		"push_speed": push_speed,
	}
	for field: String in positives:
		var value: float = positives[field]
		if value <= 0.0:
			problems.append("%s deve ser maior que zero" % field)
	var non_negatives := {
		"dodge_invulnerability": dodge_invulnerability,
		"input_buffer_window": input_buffer_window,
		"vault_hold_time": vault_hold_time,
		"crawl_hold_time": crawl_hold_time,
		"climb_hold_time": climb_hold_time,
		"push_help_speed": push_help_speed,
		"aim_assist_range": aim_assist_range,
		"aim_assist_cone_degrees": aim_assist_cone_degrees,
		"aim_assist_max_correction_degrees": aim_assist_max_correction_degrees,
	}
	for field: String in non_negatives:
		var value: float = non_negatives[field]
		if value < 0.0:
			problems.append("%s não pode ser negativo" % field)
	if dodge_charges < 1:
		problems.append("dodge_charges deve ser pelo menos 1")
	if not (crouch_speed <= walk_speed and walk_speed <= run_speed):
		problems.append("as velocidades devem seguir agachado <= andar <= correr")
	if dodge_invulnerability > dodge_duration:
		problems.append("dodge_invulnerability não pode passar de dodge_duration")
	return problems


## Tempo segurando a direção contra o obstáculo antes de atravessar.
func traversal_hold_time(kind: Traversal) -> float:
	match kind:
		Traversal.CRAWL:
			return crawl_hold_time
		Traversal.CLIMB:
			return climb_hold_time
		_:
			return vault_hold_time


## Duração da travessia.
func traversal_duration(kind: Traversal) -> float:
	match kind:
		Traversal.CRAWL:
			return crawl_duration
		Traversal.CLIMB:
			return climb_duration
		_:
			return vault_duration
