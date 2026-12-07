extends TestCase
## UI03: as Opções guardam vídeo e idioma. Um arquivo de opções mexido à mão nunca põe um
## valor fora das listas no jogo.


func test_defaults() -> void:
	var settings := GameSettings.new()
	assert_eq(settings.resolution, Vector2i(1280, 720), "resolução padrão")
	assert_true(settings.fullscreen, "em tela cheia, na resolução nativa")
	assert_eq(settings.fps_limit, 60, "limite de 60 FPS")
	assert_eq(settings.locale, "pt_BR", "em português (RNF06)")
	assert_eq(settings.resolution_label(), "1280 x 720", "o texto da resolução")
	assert_eq(
		settings.resolution_option_label(),
		"1280 x 720 (na janela)",
		"em tela cheia, as Opções dizem que a resolução escolhida é a da janela"
	)
	settings.toggle_fullscreen()
	assert_eq(settings.resolution_option_label(), "1280 x 720", "na janela, só a resolução")
	settings.resolution = Vector2i(1920, 1080)
	assert_eq(
		settings.resolution_option_label(Vector2i(1920, 1040)),
		"1920 x 1080 (cabe 1600 x 900)",
		"se não cabe na tela, mostra o tamanho que a janela usa"
	)
	settings.resolution = Vector2i(1280, 720)
	settings.toggle_fullscreen()
	assert_eq(settings.fullscreen_label(), "Ligada", "o da tela cheia")
	assert_eq(settings.fps_limit_label(), "60", "o do limite")
	assert_eq(settings.locale_label(), "Português", "e o do idioma")


func test_stepping_goes_around_the_lists() -> void:
	var settings := GameSettings.new()
	settings.step_resolution(1)
	assert_eq(settings.resolution, Vector2i(1600, 900), "a resolução seguinte")
	settings.step_resolution(-2)
	assert_eq(settings.resolution, Vector2i(2560, 1440), "para trás dá a volta")
	settings.step_fps_limit(-1)
	assert_eq(settings.fps_limit, 30, "o limite anterior")
	settings.step_fps_limit(-1)
	assert_eq(settings.fps_limit, 0, "e a volta chega no sem limite")
	assert_eq(settings.fps_limit_label(), "Sem limite", "que tem nome próprio")
	settings.toggle_fullscreen()
	assert_false(settings.fullscreen, "a tela cheia desliga")
	assert_eq(settings.fullscreen_label(), "Desligada", "e o texto acompanha")
	settings.step_locale(1)
	assert_eq(settings.locale, "pt_BR", "com um idioma só, trocar não muda nada")


func test_round_trip_through_a_dictionary() -> void:
	var settings := GameSettings.new()
	settings.step_resolution(2)
	settings.toggle_fullscreen()
	settings.step_fps_limit(1)
	var problems := PackedStringArray()
	# O JSON devolve todo número como real; a leitura precisa aceitar.
	var data: Dictionary = JSON.parse_string(JSON.stringify(settings.to_dict()))
	var loaded := GameSettings.from_dict(data, problems)
	assert_eq(problems.size(), 0, "o que foi gravado é lido sem problema")
	assert_eq(loaded.resolution, Vector2i(1920, 1080), "a resolução volta igual")
	assert_false(loaded.fullscreen, "a tela cheia também")
	assert_eq(loaded.fps_limit, 120, "e o limite de FPS")


func test_window_fits_the_screen() -> void:
	var laptop := Vector2i(1920, 1032)
	assert_eq(
		GameSettings.fit_resolution(Vector2i(1280, 720), laptop),
		Vector2i(1280, 720),
		"uma janela que cabe fica como foi escolhida"
	)
	assert_eq(
		GameSettings.fit_resolution(Vector2i(1920, 1080), laptop),
		Vector2i(1600, 900),
		"sem espaço para a barra de tarefas, vale a maior da lista que cabe"
	)
	assert_eq(
		GameSettings.fit_resolution(Vector2i(2560, 1440), Vector2i(1024, 600)),
		Vector2i(1024, 600),
		"numa tela menor que todas, a janela ocupa a área livre"
	)
	assert_eq(
		GameSettings.fit_resolution(Vector2i(1600, 900), Vector2i.ZERO),
		Vector2i(1600, 900),
		"sem saber o tamanho da tela, fica a escolhida"
	)


func test_bad_values_fall_back_to_defaults() -> void:
	var cases: Array[Dictionary] = [
		{},
		{"resolution": [123, 456], "fullscreen": "sim", "fps_limit": 61, "locale": "xx"},
		{"resolution": "1920x1080", "fullscreen": 1, "fps_limit": "60", "locale": 7},
		{"resolution": [1920.5, 1080], "fullscreen": null, "fps_limit": 60.5, "locale": null},
		{"resolution": [1920], "fullscreen": [], "fps_limit": -1, "locale": ["pt_BR"]},
		{"resolution": [1e30, 1e30], "fullscreen": {}, "fps_limit": 1e30, "locale": ""},
	]
	for data: Dictionary in cases:
		var problems := PackedStringArray()
		var loaded := GameSettings.from_dict(data, problems)
		assert_eq(problems.size(), 4, "os quatro campos com defeito são apontados")
		assert_eq(loaded.resolution, Vector2i(1280, 720), "a resolução volta ao padrão")
		assert_true(loaded.fullscreen, "a tela cheia também")
		assert_eq(loaded.fps_limit, 60, "o limite também")
		assert_eq(loaded.locale, "pt_BR", "e o idioma")


func test_one_bad_field_does_not_spoil_the_others() -> void:
	var problems := PackedStringArray()
	var data := {"resolution": [1600, 900], "fullscreen": true, "fps_limit": 999, "locale": "pt_BR"}
	var loaded := GameSettings.from_dict(data, problems)
	assert_eq(problems.size(), 1, "só o campo com defeito é apontado")
	assert_eq(loaded.resolution, Vector2i(1600, 900), "os outros valem")
	assert_true(loaded.fullscreen, "inclusive a tela cheia")
	assert_eq(loaded.fps_limit, 60, "e o defeituoso volta ao padrão")
