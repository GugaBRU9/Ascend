class_name Cutscene
extends CanvasLayer
## As ferramentas dos momentos sem controle do roteiro: escurecer e clarear a tela, o
## clarão, o letreiro de data e hora, esperar e tirar os botões do jogador.
##
## Cada ação devolve um sinal para o roteiro esperar com `await`. Os tempos não andam com o
## jogo pausado (menus e diálogos), como o resto do jogo.

## Emitido quando a tela termina de escurecer ou clarear, ou quando uma transição é trocada
## por outra no meio (quem esperava a primeira não fica preso).
signal faded

## Camada acima do HUD e abaixo dos menus.
const LAYER: int = 90
const TITLE_SIZE: int = 26
const SUBTITLE_SIZE: int = 15
const SUBTITLE_WIDTH: float = 640.0
## A menor espera que um `Timer` aceita, em segundos.
const MIN_WAIT: float = 0.001

## O protagonista, cujos botões são tirados nos momentos sem controle.
var player: Player

var _veil: ColorRect
var _title: Label
var _subtitle: Label
var _tween: Tween


func _init() -> void:
	layer = LAYER
	_veil = ColorRect.new()
	_veil.color = Color(0.0, 0.0, 0.0, 0.0)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_veil)
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_CENTER)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.grow_vertical = Control.GROW_DIRECTION_BOTH
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	_title = _make_label(TITLE_SIZE)
	column.add_child(_title)
	_subtitle = _make_label(SUBTITLE_SIZE)
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle.custom_minimum_size.x = SUBTITLE_WIDTH
	column.add_child(_subtitle)


## Tira (falso) ou devolve (verdadeiro) os botões do jogador.
func set_control(enabled: bool) -> void:
	if is_instance_valid(player):
		player.controls_enabled = enabled


func has_control() -> bool:
	return is_instance_valid(player) and player.controls_enabled


## Cobre a tela com `color` em `time` segundos.
func fade_out(time: float = 0.6, color: Color = Color.BLACK) -> Signal:
	_veil.color = Color(color, _veil.color.a)
	return _fade_to(1.0, time)


## Descobre a tela em `time` segundos.
func fade_in(time: float = 0.6) -> Signal:
	return _fade_to(0.0, time)


## Diz se a tela está coberta.
func is_covered() -> bool:
	return _veil.color.a > 0.5


## Cobre a tela na hora, sem transição: para um lugar que começa no escuro.
func cover(color: Color = Color.BLACK) -> void:
	_kill_tween()
	_veil.color = Color(color, 1.0)


## O letreiro no meio da tela, com um texto menor embaixo; some com `clear_title`.
func show_title(title: String, subtitle: String = "") -> void:
	_title.text = title
	_subtitle.text = subtitle


func clear_title() -> void:
	_title.text = ""
	_subtitle.text = ""


func title_text() -> String:
	return _title.text


## Espera `seconds` de jogo (não anda com o jogo pausado). O relógio é filho desta camada:
## se o lugar sai de cena antes, ele vai junto e o roteiro que esperava não volta.
func wait(seconds: float) -> Signal:
	var timer := Timer.new()
	timer.one_shot = true
	timer.wait_time = maxf(seconds, MIN_WAIT)
	timer.timeout.connect(timer.queue_free)
	add_child(timer)
	timer.start()
	return timer.timeout


func _fade_to(alpha: float, time: float) -> Signal:
	_kill_tween()
	_tween = create_tween()
	_tween.set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	_tween.tween_property(_veil, "color:a", alpha, maxf(time, 0.01))
	_tween.finished.connect(faded.emit)
	return faded


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
		faded.emit()


func _make_label(font_size: int) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Palette.TEXT)
	label.add_theme_color_override("font_outline_color", Palette.TEXT_OUTLINE)
	label.add_theme_constant_override("outline_size", 4)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
