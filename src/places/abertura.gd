extends GameLevel
## Cena 0 do prólogo: a abertura a frio do "Novo jogo". Alguns segundos sem controle no
## terraço, à noite, um dia e meio depois do começo: o Caio e a Lia seguram a porta de
## ferro, a horda bate do outro lado e a rua inteira geme lá embaixo. As falas vêm na
## caixa de diálogo, que para a cena até o jogador avançar. A tela escurece, e o jogo
## volta para a manhã de quarta-feira, no apartamento (cena 1).
##
## Ela só cria expectativa: não ensina nada, não salva (`cinematic`) e não pode ser
## carregada. Fora da conversa, Confirmar ou Voltar pulam direto para o apartamento, que
## abre com o próprio letreiro; na conversa, Confirmar avança a fala. Nada além da abertura
## é pulado.

## Emitido quando a abertura termina, inteira ou pulada, antes de o apartamento abrir.
signal finished

const CAIO: StringName = &"caio"
const LIA: StringName = &"lia"
## Onde o Caio segura a porta e onde a Lia fica, em metros.
const CAIO_SPOT := Vector2(3.0, 4.3)
const LIA_SPOT := Vector2(4.5, 4.7)
const FIRST_FADE: float = 1.6
const LAST_FADE: float = 1.8
## Tremor da câmera a cada batida na porta, em metros; a última é a mais forte.
const KNOCK_SHAKE: float = 0.25
const LAST_KNOCK_SHAKE: float = 0.5
const KNOCK_LINE: String = "(TUM. TUM. Do outro lado da porta de ferro.)"
const CAIO_LINE: String = "Ela aguenta. Tem que aguentar."
const LIA_LINE: String = "Eles não cansam."
const STREET_LINE: String = "(Lá embaixo, a rua inteira geme. Milhares deles.)"
## Quanto tempo depois de a abertura começar o botão de pular passa a valer, em segundos:
## o aperto que escolheu o "Novo jogo" não pula nada.
const SKIP_GRACE: float = 0.5
const SKIP_HINT_KEYBOARD: String = "[Enter] pular"
const SKIP_HINT_GAMEPAD: String = "[A] pular"
const HINT_MARGIN: int = 24
const HINT_FONT_SIZE: int = 14

var _done: bool = false
var _elapsed: float = 0.0
var _hint: Label


## Diz se a abertura já terminou (inteira ou pulada).
func is_done() -> bool:
	return _done


## Pula o resto da abertura e segue para o apartamento.
func skip() -> void:
	_finish()


func _start() -> void:
	_place_companions()
	_build_skip_hint()
	# A dica de pular sai da tela durante a conversa: ali, Confirmar avança a fala.
	dialogue_box.opened.connect(_on_conversation_shown.bind(true))
	dialogue_box.closed.connect(_on_conversation_shown.bind(false))
	_play()


## O(1): conta o tempo e lê o botão de pular.
func _process(delta: float) -> void:
	super(delta)
	if _done:
		return
	_elapsed += delta
	if _elapsed >= SKIP_GRACE and (MenuInput.accept() or MenuInput.back()):
		skip()


# O Caio e a Lia estão no terraço sem entrar na história: as marcas do grupo só são postas
# quando cada um entra de verdade (cenas 3 e 4).
func _party_ids() -> Array[StringName]:
	return [CAIO, LIA]


func _place_companions() -> void:
	for companion_id: StringName in [CAIO, LIA]:
		var companion := party.member(companion_id)
		if companion == null:
			continue
		companion.fights = false
		var spot := CAIO_SPOT if companion_id == CAIO else LIA_SPOT
		companion.global_position = spot * GameConfig.PX_PER_M
		companion.reset_physics_interpolation()
		companion.guide_to(spot)


func _play() -> void:
	cutscene.cover()
	await cutscene.wait(0.6)
	await cutscene.fade_in(FIRST_FADE)
	await _knock(KNOCK_SHAKE, 1.0)
	await _knock(KNOCK_SHAKE, 0.8)
	if _done:
		return
	await say(
		[
			line("", KNOCK_LINE),
			from(CAIO, CAIO_LINE),
			line("", STREET_LINE),
			from(LIA, LIA_LINE),
		]
	)
	if _done:
		return
	await _knock(LAST_KNOCK_SHAKE, 1.4)
	await cutscene.fade_out(LAST_FADE)
	await cutscene.wait(0.6)
	_finish()


# Uma batida na porta de ferro (a câmera treme), e a espera até a próxima coisa.
func _knock(shake: float, pause: float) -> Signal:
	camera.shake(shake)
	return cutscene.wait(pause)


func _on_conversation_shown(_dialogue_id: StringName, shown: bool) -> void:
	if is_instance_valid(_hint):
		_hint.visible = not shown and not _done


# Inteira ou pulada, a abertura acaba uma vez só. Nos testes (`acts_on_travel` desligado),
# só avisa; no jogo, o apartamento abre como partida nova, sem save pendente.
func _finish() -> void:
	if _done:
		return
	_done = true
	if is_instance_valid(_hint):
		_hint.visible = false
	finished.emit()
	if not acts_on_travel:
		return
	var error := get_tree().change_scene_to_file(Places.path_of(Places.START))
	if error != OK:
		GameLog.error("lugar", "Não foi possível abrir o apartamento (erro %d)." % error)


# A dica de pular, no canto de baixo, acima até do escuro da cena.
func _build_skip_hint() -> void:
	var layer := CanvasLayer.new()
	layer.layer = Cutscene.LAYER + 1
	add_child(layer)
	_hint = Label.new()
	_hint.text = SKIP_HINT_GAMEPAD if InputDevice.is_gamepad() else SKIP_HINT_KEYBOARD
	_hint.add_theme_font_size_override("font_size", HINT_FONT_SIZE)
	_hint.add_theme_color_override("font_color", Palette.TEXT)
	_hint.add_theme_color_override("font_outline_color", Palette.TEXT_OUTLINE)
	_hint.add_theme_constant_override("outline_size", 4)
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_hint)
	_hint.set_anchors_and_offsets_preset(
		Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, HINT_MARGIN
	)
