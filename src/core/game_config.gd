class_name GameConfig
extends RefCounted
## Constantes de escala e simulação usadas pelo jogo inteiro.
##
## Os documentos de requisitos falam em metros e segundos; a engine trabalha em pixels.
## Toda conversão passa por aqui, para a escala existir em um lugar só.

## Pixels de mundo por metro.
const PX_PER_M: float = 32.0

## Passos de física por segundo. Deve acompanhar `physics/common/physics_ticks_per_second`.
const PHYSICS_HZ: int = 60


static func to_px(meters: float) -> float:
	return meters * PX_PER_M


static func to_m(pixels: float) -> float:
	return pixels / PX_PER_M
