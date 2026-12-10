class_name StoryCase
extends FlowCase
## Base dos testes de fluxo que jogam os lugares da história: toda fala é uma conversa na
## caixa de diálogo, que para o jogo, e estes passos a leem como um jogador (Interagir a
## cada fala), devolvendo o que foi mostrado para o teste conferir.

## Quantos toques `play` dá nas conversas antes de desistir (uma caixa que nunca fecha).
const MAX_PLAY_TAPS: int = 400


## Avança a conversa aberta até ela fechar, escolhendo a opção `choice` (contada de zero)
## sempre que houver escolhas. Desiste depois de `taps` toques.
func finish_dialogue(level: GameLevel, choice: int = 0, taps: int = 30) -> void:
	for _try: int in taps:
		if not level.dialogue_box.is_open():
			return
		if choice > 0 and not level.dialogue_box.choice_texts().is_empty():
			for _step: int in choice:
				await tap(InputScheme.MOVE_DOWN)
				await frames(1)
		await tap(InputScheme.INTERACT)
		await frames(2)


## A fala na caixa agora, como "Quem: texto" (só "texto" na narração); vazio com a caixa
## fechada.
func shown_line(level: GameLevel) -> String:
	var box := level.dialogue_box
	if not box.is_open():
		return ""
	if box.speaker_text().is_empty():
		return box.line_text()
	return "%s: %s" % [box.speaker_text(), box.line_text()]


## Lê as conversas abertas até a caixa fechar (as que esperam na fila também), escolhendo
## sempre a primeira opção, e devolve as falas mostradas, na ordem, como `shown_line`.
## Desiste depois de `taps` toques.
func read_dialogue(level: GameLevel, taps: int = 40) -> PackedStringArray:
	var lines := PackedStringArray()
	for _try: int in taps:
		if not level.dialogue_box.is_open():
			break
		var shown := shown_line(level)
		if not shown.is_empty() and (lines.is_empty() or lines[lines.size() - 1] != shown):
			lines.append(shown)
		await tap(InputScheme.INTERACT)
		await frames(2)
	return lines


## Espera `count` passos de física de jogo andando, como um jogador que lê cada conversa
## que abre no caminho até o fim (os passos com a caixa aberta não contam: o jogo está
## parado). Devolve as falas lidas, como `read_dialogue`.
func play(level: GameLevel, count: int) -> PackedStringArray:
	return await play_until(level, func() -> bool: return false, count)


## Como `play`, mas para assim que `done` valer, mesmo com uma conversa aberta (para o teste
## ver a fala ou a escolha que esperava). Desiste depois de `count` passos andando.
func play_until(level: GameLevel, done: Callable, count: int) -> PackedStringArray:
	var lines := PackedStringArray()
	var left := count
	var taps := 0
	while left > 0 and taps < MAX_PLAY_TAPS and not done.call():
		if level.dialogue_box.is_open():
			var shown := shown_line(level)
			if not shown.is_empty() and (lines.is_empty() or lines[lines.size() - 1] != shown):
				lines.append(shown)
			await tap(InputScheme.INTERACT)
			await frames(2)
			taps += 1
			continue
		await frames(1)
		left -= 1
	return lines


## Interage com `piece` como o jogador (ela ou a área de interação dentro dela, como num
## ponto de interesse): lê o comentário que abrir (de quem interage e do companheiro perto)
## e espera o que vem depois dele, como a tela de um armazém. Devolve as falas lidas.
func use(level: GameLevel, piece: Node) -> PackedStringArray:
	var target := piece as Interactable
	if target == null and piece != null:
		for child: Node in piece.get_children():
			if child is Interactable:
				target = child as Interactable
				break
	if target == null:
		assert_true(false, "nada para interagir em %s" % piece)
		return PackedStringArray()
	target.interact(level.player)
	await frames(1)
	var lines := await read_dialogue(level)
	await frames(2)
	return lines
