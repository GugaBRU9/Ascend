class_name DialogueBox
extends CanvasLayer
## Caixa de diálogo na parte de baixo da tela (RF14.3): o nome de quem fala, a fala e, nas
## escolhas, até 4 opções. Enquanto está aberta, o jogo fica pausado; a pausa é pedida ao
## `GamePause`, para não disputar com os menus.
##
## A condução do diálogo é do `DialogueRunner`; esta caixa só mostra e lê os botões.
## Avançar e confirmar: Interagir, Atacar ou Confirmar. Trocar de opção: cima e baixo. Os
## nomes dos botões no rodapé mudam sozinhos entre teclado e controle (UI08).

signal opened(dialogue_id: StringName)
signal closed(dialogue_id: StringName)

const ADVANCE_ACTIONS: Array[StringName] = [InputScheme.INTERACT, InputScheme.ATTACK, &"ui_accept"]
const UP_ACTIONS: Array[StringName] = [InputScheme.MOVE_UP, &"ui_up"]
const DOWN_ACTIONS: Array[StringName] = [InputScheme.MOVE_DOWN, &"ui_down"]
const SIDE_MARGIN: int = 150
const BOTTOM_MARGIN: int = 24
const MIN_HEIGHT: float = 150.0
const SPEAKER_FONT_SIZE: int = 18
const TEXT_FONT_SIZE: int = 17
const HINT_FONT_SIZE: int = 13
const SELECTED_MARK: String = "> "
const UNSELECTED_MARK: String = "   "
const DIM: Color = Color(1.0, 1.0, 1.0, 0.6)

var _runner: DialogueRunner = DialogueRunner.new()
var _speaker: Label
var _text: Label
var _choice_list: VBoxContainer
var _hint: Label
var _choice_labels: Array[Label] = []
var _choice_texts: PackedStringArray = PackedStringArray()
var _selected: int = 0
var _dialogue_id: StringName = &""
# Só aceita botões depois que os de avançar foram soltos, para o aperto que abriu a
# conversa não pular a primeira fala.
var _armed: bool = false
# O diálogo acabou, mas a caixa espera os botões serem soltos antes de devolver o jogo,
# para o aperto que fechou a conversa não virar uma ação do personagem.
var _closing: bool = false


func _init() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()
	_runner.line_shown.connect(_on_line_shown)
	_runner.choices_shown.connect(_on_choices_shown)
	_runner.finished.connect(_on_finished)
	set_process(false)


func _ready() -> void:
	InputDevice.device_changed.connect(_on_device_changed)
	# A engine liga o `_process` sozinha ao aprontar; fechada, a caixa não lê os botões.
	set_process(visible or _closing)


# Sair de cena no meio de uma conversa não deixa o jogo pausado.
func _exit_tree() -> void:
	if not visible:
		return
	visible = false
	set_process(false)
	GamePause.release(self)


## Abre a caixa com um diálogo e pausa o jogo. Devolve falso se já há uma conversa aberta
## ou se o diálogo não tem por onde começar.
func open(dialogue: DialogueScript, state: StoryState) -> bool:
	if is_open() or dialogue == null or state == null or not is_inside_tree():
		return false
	if not dialogue.has_node(dialogue.start):
		return false
	_dialogue_id = dialogue.id
	_armed = false
	_closing = false
	_clear_choices()
	_speaker.text = ""
	_text.text = ""
	visible = true
	set_process(true)
	GamePause.hold(self)
	opened.emit(_dialogue_id)
	# Um diálogo sem nenhuma fala que valha agora termina aqui mesmo; a caixa fecha no
	# quadro seguinte.
	_runner.start(dialogue, state)
	return true


func is_open() -> bool:
	return visible


## Nome de quem fala agora, como aparece na caixa.
func speaker_text() -> String:
	return _speaker.text


## A fala na tela agora.
func line_text() -> String:
	return _text.text


## Os textos das opções oferecidas agora; vazio fora de uma escolha.
func choice_texts() -> PackedStringArray:
	return _choice_texts


func selected_choice() -> int:
	return _selected


## Lê os botões a cada quadro, mesmo com o jogo pausado. O(1).
func _process(_delta: float) -> void:
	if _closing:
		if not _any_pressed(ADVANCE_ACTIONS):
			_close()
		return
	if not _armed:
		_armed = not _any_pressed(ADVANCE_ACTIONS)
		return
	if not _runner.is_choosing():
		if _any_just_pressed(ADVANCE_ACTIONS):
			_runner.advance()
		return
	if _any_just_pressed(UP_ACTIONS):
		_select(_selected - 1)
	elif _any_just_pressed(DOWN_ACTIONS):
		_select(_selected + 1)
	elif _any_just_pressed(ADVANCE_ACTIONS):
		_runner.choose(_selected)


func _build() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", SIDE_MARGIN)
	margin.add_theme_constant_override("margin_right", SIDE_MARGIN)
	margin.add_theme_constant_override("margin_bottom", BOTTOM_MARGIN)
	add_child(margin)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_END
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(column)
	var background := StyleBoxFlat.new()
	background.bg_color = Palette.DIALOGUE_BACKGROUND
	background.border_color = Palette.TEXT
	background.set_border_width_all(1)
	background.set_content_margin_all(16.0)
	background.set_corner_radius_all(6)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(0.0, MIN_HEIGHT)
	panel.add_theme_stylebox_override("panel", background)
	column.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	panel.add_child(content)
	_speaker = _make_label(SPEAKER_FONT_SIZE, Palette.NOISE)
	content.add_child(_speaker)
	_text = _make_label(TEXT_FONT_SIZE, Palette.TEXT)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(_text)
	_choice_list = VBoxContainer.new()
	content.add_child(_choice_list)
	_hint = _make_label(HINT_FONT_SIZE, DIM)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	content.add_child(_hint)


func _make_label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _select(index: int) -> void:
	if _choice_labels.is_empty():
		return
	_selected = posmod(index, _choice_labels.size())
	for position: int in _choice_labels.size():
		var chosen := position == _selected
		var mark := SELECTED_MARK if chosen else UNSELECTED_MARK
		_choice_labels[position].text = mark + _choice_texts[position]
		_choice_labels[position].modulate = Color.WHITE if chosen else DIM


func _clear_choices() -> void:
	for label: Label in _choice_labels:
		label.queue_free()
	_choice_labels.clear()
	_choice_texts = PackedStringArray()
	_selected = 0


func _refresh_hint() -> void:
	var gamepad := InputDevice.is_gamepad()
	if _runner.is_choosing():
		var up := InputPrompts.label(InputScheme.MOVE_UP, gamepad)
		var down := InputPrompts.label(InputScheme.MOVE_DOWN, gamepad)
		var move := up if up == down else "%s / %s" % [up, down]
		_hint.text = (
			"[%s] escolher   %s"
			% [move, InputPrompts.hint(InputScheme.INTERACT, "confirmar", gamepad)]
		)
	else:
		_hint.text = InputPrompts.hint(InputScheme.INTERACT, "continuar", gamepad)


func _close() -> void:
	visible = false
	set_process(false)
	_closing = false
	_clear_choices()
	GamePause.release(self)
	closed.emit(_dialogue_id)


func _any_pressed(actions: Array[StringName]) -> bool:
	for action: StringName in actions:
		if Input.is_action_pressed(action):
			return true
	return false


func _any_just_pressed(actions: Array[StringName]) -> bool:
	for action: StringName in actions:
		if Input.is_action_just_pressed(action):
			return true
	return false


func _on_line_shown(line: DialogueLine) -> void:
	_clear_choices()
	_speaker.text = line.speaker
	_speaker.visible = not line.speaker.is_empty()
	_text.text = line.text
	_refresh_hint()


# As opções aparecem embaixo da última fala, que continua na tela.
func _on_choices_shown(choices: Array[DialogueChoice]) -> void:
	_clear_choices()
	for choice: DialogueChoice in choices:
		_choice_texts.append(choice.text)
		var label := _make_label(TEXT_FONT_SIZE, Palette.TEXT)
		label.mouse_filter = Control.MOUSE_FILTER_STOP
		label.mouse_entered.connect(_select.bind(_choice_labels.size()))
		_choice_list.add_child(label)
		_choice_labels.append(label)
	_select(0)
	_refresh_hint()


func _on_finished() -> void:
	_closing = true


# O rodapé troca o nome dos botões quando o jogador troca de dispositivo (UI08).
func _on_device_changed(_device: int) -> void:
	if visible and not _closing:
		_refresh_hint()
