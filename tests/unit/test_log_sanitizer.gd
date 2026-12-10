extends TestCase
## CA04: o log não mostra caminhos completos de pastas do sistema.

var _sanitizer: LogSanitizer


func before_each() -> void:
	_sanitizer = LogSanitizer.new()
	_sanitizer.add_known_dir("/home/fulano/.local/share/godot/app_userdata/Fragmentos", "user://")
	_sanitizer.add_known_dir("/home/fulano/projetos/Ascend/", "res://")
	_sanitizer.add_known_dir("/home/fulano", "~")


func test_user_data_dir_becomes_user_alias() -> void:
	var clean := _sanitizer.sanitize(
		"Falha ao abrir /home/fulano/.local/share/godot/app_userdata/Fragmentos/saves/1.json"
	)
	assert_eq(clean, "Falha ao abrir user://saves/1.json", "pasta de dados vira user://")


func test_project_dir_becomes_res_alias() -> void:
	var clean := _sanitizer.sanitize("Erro em /home/fulano/projetos/Ascend/src/x.gd")
	assert_eq(clean, "Erro em res://src/x.gd", "pasta do projeto vira res://")


func test_home_dir_becomes_tilde() -> void:
	var clean := _sanitizer.sanitize("Importado de /home/fulano/Documentos/save.json")
	assert_eq(clean, "Importado de ~/Documentos/save.json", "pasta do usuário vira ~")
	assert_false(clean.contains("fulano"), "o nome do usuário não aparece")


func test_unknown_unix_path_keeps_only_the_file_name() -> void:
	var clean := _sanitizer.sanitize("Erro ao ler /etc/ssl/certs/ca.pem agora")
	assert_eq(clean, "Erro ao ler <caminho>/ca.pem agora", "sobra só o nome do arquivo")


func test_windows_path_keeps_only_the_file_name() -> void:
	var clean := _sanitizer.sanitize("Erro em C:\\Users\\Fulano de Tal\\Jogos\\x.txt")
	assert_eq(clean, "Erro em <caminho>/x.txt", "caminho do Windows com espaços é limpo")
	assert_false(clean.contains("Fulano"), "o nome do usuário não aparece")


func test_engine_paths_and_plain_text_are_untouched() -> void:
	var message := "Cena res://src/world/test_arena.tscn a 6 m/s; log em user://logs/a.log"
	assert_eq(_sanitizer.sanitize(message), message, "res://, user:// e texto comum ficam iguais")


func test_short_dirs_are_ignored() -> void:
	var sanitizer := LogSanitizer.new()
	sanitizer.add_known_dir("/", "raiz")
	sanitizer.add_known_dir("", "vazio")
	assert_eq(sanitizer.sanitize("velocidade 3 m/s"), "velocidade 3 m/s", "o texto não é alterado")
