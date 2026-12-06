class_name Combatant
extends CharacterBody2D
## Alguém que os infectados podem perseguir e atingir: o protagonista e os companheiros.
##
## Base comum para o `EnemyField` tratar todos do grupo do mesmo jeito. Quem estende
## redefine o raio do corpo, o que acontece ao levar um golpe e quando pode ser alvo.


## Posição em metros.
func position_m() -> Vector2:
	return global_position / GameConfig.PX_PER_M


## Raio do corpo, em metros.
func body_radius_m() -> float:
	return 0.35


## Aplica um golpe recebido. Devolve falso se ele não tirou vida.
func take_hit(_hit: HitInfo) -> bool:
	return false


## Falso quando os infectados devem ignorá-lo (morto ou caído).
func can_be_targeted() -> bool:
	return true
