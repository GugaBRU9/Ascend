extends TestCase
## Geometria do golpe: o setor de círculo à frente de quem bate.

const REACH: float = 1.7
const ARC: float = deg_to_rad(110.0)
const RADIUS: float = 0.38


func test_hits_a_target_straight_ahead() -> void:
	assert_true(_covers(Vector2(1.5, 0.0)), "alvo à frente e dentro do alcance é atingido")


func test_misses_a_target_out_of_reach() -> void:
	assert_false(_covers(Vector2(2.2, 0.0)), "alvo além do alcance não é atingido")


func test_the_target_edge_counts() -> void:
	assert_true(_covers(Vector2(2.0, 0.0)), "basta a borda do alvo entrar no alcance")


func test_misses_a_target_behind() -> void:
	assert_false(_covers(Vector2(-1.0, 0.0)), "alvo atrás não é atingido")


func test_arc_limits_the_sides() -> void:
	var inside := Vector2.from_angle(deg_to_rad(50.0)) * 1.2
	var outside := Vector2.from_angle(deg_to_rad(100.0)) * 1.2
	assert_true(_covers(inside), "a 50 graus do centro, dentro do arco de 110")
	assert_false(_covers(outside), "a 100 graus do centro, fora do arco")


func test_overlapping_target_is_always_hit() -> void:
	assert_true(_covers(Vector2(-0.1, 0.0)), "alvo em cima de quem bate é atingido")


func test_hit_info_uses_the_same_rule() -> void:
	var hit := HitInfo.new()
	hit.origin = Vector2(10.0, 10.0)
	hit.direction = Vector2.UP
	hit.reach = REACH
	hit.arc = ARC
	assert_true(hit.covers(Vector2(10.0, 8.6), RADIUS), "alvo à frente do golpe")
	assert_false(hit.covers(Vector2(10.0, 11.4), RADIUS), "alvo atrás do golpe")


func _covers(target: Vector2) -> bool:
	return HitArc.covers(Vector2.ZERO, Vector2.RIGHT, REACH, ARC, target, RADIUS)
