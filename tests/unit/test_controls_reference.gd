extends TestCase
## UI09: a tela de Controles mostra o esquema inteiro, lido da mesma tabela que o jogo usa.


func test_table_follows_the_scheme() -> void:
	var rows := ControlsReference.rows()
	assert_eq(rows.size(), 16, "uma linha por ação do UI09, fora a habilidade do Catalisador")
	var by_name := {}
	for row: ControlsReference.Row in rows:
		assert_false(row.keyboard.is_empty(), "%s tem botão no teclado" % row.name)
		assert_false(row.gamepad.is_empty(), "%s tem botão no controle" % row.name)
		by_name[row.name] = row
	var move := by_name["Mover"] as ControlsReference.Row
	assert_eq(move.keyboard, "W A S D", "mover no teclado")
	var dodge := by_name["Esquiva"] as ControlsReference.Row
	assert_eq(dodge.keyboard, "Espaço", "esquiva no teclado")
	assert_eq(dodge.gamepad, "A", "e no controle")
	var pause := by_name["Pausa"] as ControlsReference.Row
	assert_eq(pause.keyboard, "Esc", "pausa no teclado")
	assert_eq(pause.gamepad, "Start", "e no controle")
	var tabs := by_name["Trocar de aba, nos menus"] as ControlsReference.Row
	assert_eq(tabs.keyboard, "Q e E", "trocar de aba no teclado")
	assert_eq(tabs.gamepad, "LB e RB", "e no controle")
	var quick := by_name["Itens rápidos 1 a 4"] as ControlsReference.Row
	assert_eq(quick.keyboard, "1 2 3 4", "itens rápidos no teclado")


func test_menu_hint_names_the_buttons_of_each_device() -> void:
	assert_eq(
		MenuInput.hint(false),
		"[W / S] escolher   [Enter] confirmar   [Esc] voltar",
		"rodapé no teclado (UI08)"
	)
	assert_eq(
		MenuInput.hint(true),
		"[Analógico] escolher   [A] confirmar   [B] voltar",
		"rodapé no controle"
	)
	assert_true(
		MenuInput.hint(false, "[A / D] mudar").contains("[A / D] mudar   [Enter]"),
		"o botão extra de uma tela entra no meio"
	)
