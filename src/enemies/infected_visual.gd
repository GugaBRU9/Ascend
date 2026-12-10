class_name InfectedVisual
extends Node2D
## Aparência provisória de um infectado e retorno visual do combate (CB06, RV01 e RV03).
##
## O infectado comum é um círculo; o cão é uma ponta de seta menor. Ele pisca ao levar um
## golpe, mostra a área do ataque enquanto se prepara e fica achatado e escuro no chão.
## Os efeitos dos fragmentos aparecem por forma, não só por cor (RV05): uma chama acima
## dele (queimadura), um anel em volta (lentidão) e duas estrelas (atordoamento).
## Só lê o estado do `Infected`; nenhuma regra depende deste nó (RV02).

const BLINK_TIME: float = 0.12
const ARC_POINTS: int = 10
const DOWNED_SCALE: float = 0.7
const FACING_MARK_WIDTH: float = 3.0
const MARK_SIZE: float = 5.0
const SLOW_RING_WIDTH: float = 2.0

var _infected: Infected
var _blink_left: float = 0.0
var _look: int = -1


func _ready() -> void:
	_infected = get_parent() as Infected
	if _infected == null:
		GameLog.error("visual", "InfectedVisual precisa ser filho direto de um Infected.")
		set_process(false)
		return
	_infected.activated.connect(_on_activated)
	_infected.hit_taken.connect(_on_hit_taken)


## Gira a forma para onde ele está virado e só redesenha quando a aparência muda (ou a
## cada quadro durante o aviso do ataque, que cresce). O(1).
func _process(delta: float) -> void:
	if not _infected.active:
		return
	var brain := _infected.brain
	_blink_left = maxf(_blink_left - delta, 0.0)
	if not brain.is_dead() and not brain.is_downed():
		rotation = brain.facing.angle()
	if brain.is_dead():
		modulate.a = maxf(modulate.a - delta / Infected.DESPAWN_TIME, 0.0)
	var look := int(brain.state) * 2 + (1 if _blink_left > 0.0 else 0) + _marks() * 100
	if look != _look or brain.state == InfectedBrain.State.WINDUP:
		_look = look
		queue_redraw()


func _draw() -> void:
	if _infected == null or not _infected.active:
		return
	var brain := _infected.brain
	var data := _infected.data
	var radius := GameConfig.to_px(data.body_radius)
	if brain.state == InfectedBrain.State.WINDUP:
		_draw_telegraph(brain, data)
	var body_scale := Vector2.ONE
	if brain.is_downed() or brain.is_dead():
		body_scale = Vector2(1.0, DOWNED_SCALE)
	draw_set_transform(Vector2.ZERO, 0.0, body_scale)
	var color := _body_color(brain)
	if data.silhouette == InfectedData.Silhouette.POINTED:
		var points := PackedVector2Array(
			[
				Vector2(radius * 1.5, 0.0),
				Vector2(-radius, radius),
				Vector2(-radius * 0.5, 0.0),
				Vector2(-radius, -radius),
			]
		)
		draw_colored_polygon(points, color)
	else:
		draw_circle(Vector2.ZERO, radius, color)
		draw_line(
			Vector2(radius * 0.4, 0.0), Vector2(radius, 0.0), Palette.ENEMY_MARK, FACING_MARK_WIDTH
		)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not brain.is_dead():
		_draw_ailments(radius)


# As marcas ficam de pé, sem girar com o corpo.
func _draw_ailments(radius: float) -> void:
	var ailments := _infected.ailments
	draw_set_transform(Vector2.ZERO, -rotation, Vector2.ONE)
	var top := -radius - MARK_SIZE * 2.0
	if ailments.is_burning():
		var flame := PackedVector2Array(
			[
				Vector2(-MARK_SIZE - 4.0, top + MARK_SIZE),
				Vector2(-4.0, top - MARK_SIZE),
				Vector2(MARK_SIZE - 4.0, top + MARK_SIZE),
			]
		)
		draw_colored_polygon(flame, EvolutionType.color(EvolutionType.Kind.FIRE))
	if ailments.is_slowed():
		var water := EvolutionType.color(EvolutionType.Kind.WATER)
		draw_arc(Vector2.ZERO, radius + 4.0, 0.0, TAU, 20, water, SLOW_RING_WIDTH)
	if ailments.is_stunned():
		var energy := EvolutionType.color(EvolutionType.Kind.ENERGY)
		for offset: float in [6.0, 14.0]:
			var center := Vector2(offset - 4.0, top)
			draw_line(center + Vector2(-3, -3), center + Vector2(3, 3), energy, 2.0)
			draw_line(center + Vector2(-3, 3), center + Vector2(3, -3), energy, 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _marks() -> int:
	var ailments := _infected.ailments
	return (
		(1 if ailments.is_burning() else 0)
		+ (2 if ailments.is_slowed() else 0)
		+ (4 if ailments.is_stunned() else 0)
	)


# A área do ataque aparece assim que ele começa a se preparar e fica mais forte até o
# bote (RNF07: o aviso é visual, não sonoro). A forma já está girada para a frente dele.
func _draw_telegraph(brain: InfectedBrain, data: InfectedData) -> void:
	var reach := GameConfig.to_px(data.attack_reach + data.lunge_distance)
	var half_arc := deg_to_rad(data.attack_arc_degrees) * 0.5
	var points := PackedVector2Array([Vector2.ZERO])
	for index: int in ARC_POINTS + 1:
		var angle := lerpf(-half_arc, half_arc, float(index) / float(ARC_POINTS))
		points.append(Vector2.from_angle(angle) * reach)
	var color := Palette.ENEMY_TELEGRAPH
	color.a *= 0.35 + 0.65 * brain.windup_ratio()
	draw_colored_polygon(points, color)


func _body_color(brain: InfectedBrain) -> Color:
	if _blink_left > 0.0:
		return Palette.HIT_FLASH
	if brain.is_downed() or brain.is_dead():
		return Palette.ENEMY_DOWNED
	return Palette.ENEMY


func _on_activated() -> void:
	modulate.a = 1.0
	rotation = 0.0
	_blink_left = 0.0
	_look = -1
	queue_redraw()


func _on_hit_taken(_result: InfectedBrain.HitResult) -> void:
	_blink_left = BLINK_TIME
