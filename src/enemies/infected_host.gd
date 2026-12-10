class_name InfectedHost
extends Node2D
## O que um infectado usa do lugar onde vive: o caminho em volta dos obstáculos, quem ele
## pode perseguir, o golpe nesses alvos e os avisos de morte, de volta para a reserva e de
## alerta da horda.
##
## O `EnemyField` estende esta classe e completa os avisos, que chegam pelo índice do
## infectado. O `Infected` conhece só esta classe, e não o `EnemyField`, para os dois
## scripts não dependerem um do outro: um ciclo de dependência entre scripts os deixa
## presos na memória até o jogo fechar. As medidas da interface são em metros.

## Quem calcula os caminhos em volta dos obstáculos. Sem ele, os infectados vão em linha
## reta.
var navigator: Navigator
## Multiplica a chance de um golpe deixar ferimento (SB05). Zero desliga os ferimentos
## por sorteio, para testes que conferem números exatos.
var injury_scale: float = 1.0

var _targets: Array[Combatant] = []


## Põe alguém na lista de quem os infectados perseguem: o protagonista e os companheiros.
## Quem sai de cena sai da lista sozinho. O(n) na lista, que tem no máximo 4 nomes.
func add_target(combatant: Combatant) -> void:
	if combatant == null or _targets.has(combatant):
		return
	_targets.append(combatant)
	combatant.tree_exiting.connect(remove_target.bind(combatant), CONNECT_ONE_SHOT)


func remove_target(combatant: Combatant) -> void:
	_targets.erase(combatant)


## Quem os infectados podem perseguir. A lista é a do próprio campo: não a altere.
func targets() -> Array[Combatant]:
	return _targets


## Direção para ir de `from_m` a `to_m` contornando os obstáculos, ou zero para seguir em
## linha reta. Todos os que vão para o mesmo destino usam o mesmo campo de fluxo (CD13).
func steer(from_m: Vector2, to_m: Vector2) -> Vector2:
	if navigator == null:
		return Vector2.ZERO
	return navigator.direction(from_m, to_m)


## Diz se um corpo de raio `body_radius_m`, em `from_px` (pixels do mundo), chega em linha
## reta a `to_m` sem esbarrar no cenário.
func path_is_clear(from_px: Vector2, body_radius_m: float, to_m: Vector2) -> bool:
	if navigator == null:
		return true
	return navigator.path_is_clear(
		from_px, to_m * GameConfig.PX_PER_M, GameConfig.to_px(body_radius_m) * 0.8
	)


## Aplica o ataque de um infectado a todos os alvos dentro do arco. Devolve verdadeiro se
## tirou vida de alguém. O(n) nos alvos, que são no máximo 4.
func strike_targets(hit: HitInfo) -> bool:
	var landed := false
	for combatant: Combatant in _targets:
		if not is_instance_valid(combatant) or not combatant.can_be_targeted():
			continue
		if not hit.covers(combatant.position_m(), combatant.body_radius_m()):
			continue
		if combatant.take_hit(hit):
			landed = true
	return landed


## O infectado do índice `slot` morreu. Sem campo que o guarde, nada a fazer.
func slot_died(_slot: int) -> void:
	pass


## O corpo do índice `slot` sumiu e pode voltar para a reserva.
func release_slot(_slot: int) -> void:
	pass


## Velocidade, em m/s, com que o infectado do índice `slot` se afasta dos vizinhos.
func separation_of(_slot: int) -> Vector2:
	return Vector2.ZERO


## Um membro da horda `horde_id` soube de um alvo em `origin_m`: a horda vai junto.
func alert_horde(_horde_id: int, _origin_m: Vector2) -> void:
	pass
