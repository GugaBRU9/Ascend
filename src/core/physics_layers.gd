class_name PhysicsLayers
extends RefCounted
## Camadas de colisão do jogo, na mesma ordem dos nomes em `project.godot`.
##
## Cada constante é o valor do bit da camada, pronto para `collision_layer` e
## `collision_mask`.

## Paredes, móveis e obstáculos: tudo o que barra a passagem.
const WORLD: int = 1
const PLAYER: int = 2
const ALLIES: int = 4
const ENEMIES: int = 8
## Áreas de interação (portas, itens, alarmes).
const INTERACTIONS: int = 16
## O que tapa a visão. Uma parede está em WORLD e em SIGHT; uma mureta baixa, só em WORLD.
const SIGHT: int = 32
