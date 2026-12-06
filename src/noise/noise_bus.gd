class_name NoiseBus
extends Node
## Ponto único por onde passa todo barulho de uma área (SB01).
##
## Quem faz barulho chama `emit_noise`; quem reage escuta `noise_made`: os infectados vão
## até a origem e a tela mostra o anel (SB02). Assim, quem faz o barulho não precisa
## conhecer quem o ouve.

signal noise_made(origin_m: Vector2, radius_m: float)


## Avisa um barulho com origem e raio em metros. Raio zero é silêncio e não avisa nada.
func emit_noise(origin_m: Vector2, radius_m: float) -> void:
	if radius_m <= 0.0:
		return
	noise_made.emit(origin_m, radius_m)
