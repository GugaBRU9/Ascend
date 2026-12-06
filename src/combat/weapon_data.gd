class_name WeaponData
extends Resource
## Dados de uma arma corpo a corpo (CB01, CB03 e MV07), em metros, segundos e graus.
##
## As armas não têm durabilidade (CB05). Cada arma é um arquivo `.tres` em `data/weapons`.

@export var display_name: String = "Arma"
## Algumas armas também são ferramenta: o pé de cabra abre portas emperradas (CB03).
@export var is_tool: bool = false

@export_group("Combo (CB01)")
## Dano de cada golpe do combo, em ordem. O tamanho da lista é o tamanho do combo.
@export var combo_damage: PackedFloat32Array = PackedFloat32Array([20.0, 20.0, 30.0])
## Tempo entre o aperto do botão e o golpe acertar.
@export var windup_time: float = 5.0 / 60.0
## Tempo parado depois de um golpe comum.
@export var recovery_time: float = 0.22
## Tempo parado depois do último golpe do combo.
@export var final_recovery_time: float = 0.36
## A partir de quando, dentro da recuperação, o próximo golpe do combo pode começar.
@export var combo_window_start: float = 0.1
## Tempo sem atacar depois do qual o combo volta ao primeiro golpe.
@export var combo_reset_time: float = 0.6

@export_group("Alcance")
## Distância que o golpe alcança a partir do centro do personagem.
@export var reach: float = 1.7
## Abertura total do arco do golpe.
@export var arc_degrees: float = 110.0
## Distância que o personagem avança ao golpear (MV07).
@export var lunge_distance: float = 0.75

@export_group("Golpe carregado (CB01)")
## Tempo segurando o botão até o golpe carregado ficar pronto.
@export var charge_time: float = 0.6
@export var charged_damage: float = 40.0
@export var charged_lunge_distance: float = 1.2
## Distância que o golpe carregado empurra o inimigo.
@export var charged_knockback: float = 2.0
@export var charged_recovery_time: float = 0.4

@export_group("Barulho (SB01)")
## Raio do barulho de um golpe.
@export var noise_radius: float = 5.0


func combo_length() -> int:
	return combo_damage.size()


## Devolve a lista de problemas encontrados nos valores; vazia quando está tudo certo.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if combo_damage.is_empty():
		problems.append("combo_damage precisa de pelo menos um golpe")
	for damage: float in combo_damage:
		if damage <= 0.0:
			problems.append("todo golpe do combo precisa de dano maior que zero")
			break
	var positives := {
		"windup_time": windup_time,
		"recovery_time": recovery_time,
		"final_recovery_time": final_recovery_time,
		"combo_reset_time": combo_reset_time,
		"reach": reach,
		"arc_degrees": arc_degrees,
		"charge_time": charge_time,
		"charged_damage": charged_damage,
		"charged_recovery_time": charged_recovery_time,
	}
	for field: String in positives:
		var value: float = positives[field]
		if value <= 0.0:
			problems.append("%s deve ser maior que zero" % field)
	var non_negatives := {
		"combo_window_start": combo_window_start,
		"lunge_distance": lunge_distance,
		"charged_lunge_distance": charged_lunge_distance,
		"charged_knockback": charged_knockback,
		"noise_radius": noise_radius,
	}
	for field: String in non_negatives:
		var value: float = non_negatives[field]
		if value < 0.0:
			problems.append("%s não pode ser negativo" % field)
	if arc_degrees > 360.0:
		problems.append("arc_degrees não pode passar de 360")
	if combo_window_start > recovery_time:
		problems.append("combo_window_start não pode passar de recovery_time")
	return problems
