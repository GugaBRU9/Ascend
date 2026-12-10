class_name HudBossBar
extends Control
## A barra de vida de um chefe (RF07.4), no alto da tela, com o nome em cima. Aparece
## quando a luta começa e some quando ele morre ou sai de jogo. Só lê o infectado; nenhuma
## regra depende dela (RV02).
##
## Na fase 2 a barra ganha um traço na metade, para a mudança não depender só da cor.

const BAR_SIZE := Vector2(420.0, 12.0)
const NAME_SIZE: int = 15
const GAP: float = 4.0
const TOP: float = 56.0

var _boss: Infected
var _title: String = ""
var _ratio: float = 1.0
var _label: Label


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(BAR_SIZE.x, BAR_SIZE.y + NAME_SIZE + GAP * 2.0)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", NAME_SIZE)
	_label.add_theme_color_override("font_color", Palette.TEXT)
	_label.add_theme_color_override("font_outline_color", Palette.TEXT_OUTLINE)
	_label.add_theme_constant_override("outline_size", 4)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.size = Vector2(BAR_SIZE.x, NAME_SIZE + GAP)
	add_child(_label)
	visible = false
	set_process(false)


## Passa a mostrar a vida de `boss`, com o nome `title`.
func track(boss: Infected, title: String) -> void:
	_boss = boss
	_title = title
	_label.text = title
	_ratio = 1.0
	visible = _is_alive()
	set_process(visible)
	queue_redraw()


## O nome mostrado, ou vazio se a barra não está na tela.
func text() -> String:
	return _title if visible else ""


func ratio() -> float:
	return _ratio


# Lê a vida a cada quadro só enquanto a barra está na tela. O(1).
func _process(_delta: float) -> void:
	if not _is_alive():
		visible = false
		set_process(false)
		return
	var current := _boss.brain.health.ratio()
	if not is_equal_approx(current, _ratio):
		_ratio = current
		queue_redraw()


func _draw() -> void:
	var bar := Rect2(Vector2(0.0, NAME_SIZE + GAP * 2.0), BAR_SIZE)
	draw_rect(bar, Palette.HUD_BACK)
	var color := Palette.HUD_HEALTH_LOW if _ratio <= BossPattern.ENRAGE_RATIO else Palette.TEXT
	draw_rect(Rect2(bar.position, Vector2(BAR_SIZE.x * _ratio, BAR_SIZE.y)), color)
	var half := bar.position.x + BAR_SIZE.x * BossPattern.ENRAGE_RATIO
	draw_line(Vector2(half, bar.position.y), Vector2(half, bar.end.y), Palette.TEXT_OUTLINE, 2.0)
	draw_rect(bar, Palette.TEXT_OUTLINE, false, 1.0)


func _is_alive() -> bool:
	return is_instance_valid(_boss) and _boss.active and not _boss.brain.is_dead()
