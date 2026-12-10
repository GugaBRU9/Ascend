class_name NoiseBus
extends Node
## Ponto único por onde passa todo barulho de uma área (SB01).
##
## Quem faz barulho chama `emit_noise` (ou `emit_steps`, para os passos); quem reage
## escuta: os infectados vão até a origem e a tela mostra o anel (SB02). Assim, quem faz o
## barulho não precisa conhecer quem o ouve.

## Todo barulho, passos incluídos: é o que os infectados ouvem (SB01).
signal noise_made(origin_m: Vector2, radius_m: float)
## Os barulhos que abrem um anel na tela (SB02): todos menos os passos. Os passos se
## repetem a cada 0,4 s enquanto o personagem anda; um anel novo a cada um deles pulsava
## sem parar, então o protagonista os mostra num anel fixo, discreto (`PlayerVisual`).
signal noise_shown(origin_m: Vector2, radius_m: float)


## Avisa um barulho com origem e raio em metros. Raio zero é silêncio e não avisa nada.
func emit_noise(origin_m: Vector2, radius_m: float) -> void:
	if radius_m <= 0.0:
		return
	noise_made.emit(origin_m, radius_m)
	noise_shown.emit(origin_m, radius_m)


## Avisa o barulho de um passo: os infectados ouvem como qualquer barulho, mas a tela não
## abre anel. Raio zero é silêncio.
func emit_steps(origin_m: Vector2, radius_m: float) -> void:
	if radius_m <= 0.0:
		return
	noise_made.emit(origin_m, radius_m)
