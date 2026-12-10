class_name HudHealthBar
extends Control
## Barra de vida do HUD (UI01), no canto inferior esquerdo. Só desenha: quem decide quando
## ela aparece é o `GameHud`.
##
## O tamanho da barra é a informação; abaixo de 50% ela também muda de cor e a cruz ao
## lado fica vermelha. Só abaixo de 25% a cruz pisca: vida baixa por muito tempo, entre um
## combate e outro, não deixa a tela piscando o tempo todo (RV05).

const BAR_SIZE := Vector2(220.0, 14.0)
const ICON_SIZE: float = 14.0
const GAP: float = 8.0
const LOW_RATIO: float = 0.5
const CRITICAL_RATIO: float = 0.25
const BLINK_SPEED: float = 6.0

var _ratio: float = 1.0
var _clock: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(ICON_SIZE + GAP + BAR_SIZE.x, BAR_SIZE.y)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Informa a fração de vida, de 0 a 1.
func set_ratio(ratio: float) -> void:
	var clamped := clampf(ratio, 0.0, 1.0)
	if is_equal_approx(clamped, _ratio):
		return
	_ratio = clamped
	queue_redraw()


func ratio() -> float:
	return _ratio


## Diz se a cruz está piscando: vida crítica.
func is_blinking() -> bool:
	return _ratio < CRITICAL_RATIO


## Só roda com a barra na tela e a vida crítica, para a cruz piscar. O(1).
func _process(delta: float) -> void:
	if not visible or not is_blinking():
		return
	_clock += delta
	queue_redraw()


func _draw() -> void:
	var low := _ratio < LOW_RATIO
	var color := Palette.HUD_HEALTH_LOW if low else Palette.HUD_HEALTH
	var icon_alpha := 0.55 + 0.45 * absf(sin(_clock * BLINK_SPEED)) if is_blinking() else 1.0
	var icon_color := Color(color, icon_alpha)
	var third := ICON_SIZE / 3.0
	draw_rect(Rect2(third, 0.0, third, ICON_SIZE), icon_color)
	draw_rect(Rect2(0.0, third, ICON_SIZE, third), icon_color)
	var bar := Rect2(Vector2(ICON_SIZE + GAP, 0.0), BAR_SIZE)
	draw_rect(bar, Palette.HUD_BACK)
	draw_rect(Rect2(bar.position, Vector2(BAR_SIZE.x * _ratio, BAR_SIZE.y)), color)
	draw_rect(bar, Palette.TEXT_OUTLINE, false, 1.0)
