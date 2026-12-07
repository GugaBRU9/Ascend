extends TestCase
## RF11 e RF11.3: os 3 espaços no disco, a gravação sem arquivo pela metade, o limite de
## tamanho e a troca de saves pela pasta de exportação.

var _store: SaveStore


func before_each() -> void:
	TestSaves.clear()
	_store = TestSaves.store()


func test_write_read_and_erase() -> void:
	assert_false(_store.has(0), "começa vazio")
	assert_eq(_store.summary(0), "vazio", "e diz isso")
	assert_eq(_store.write(0, _game(100, 2)), "", "grava")
	assert_true(_store.has(0), "o espaço 1 tem save")
	assert_false(FileAccess.file_exists(_store.path_of(0) + SaveStore.TEMP_SUFFIX), "sem sobra")
	var problems := PackedStringArray()
	var back := _store.read(0, problems)
	assert_eq(back.saved_at, 100, "lê o que gravou")
	assert_eq(_store.write(0, _game(200, 3)), "", "grava por cima")
	assert_false(FileAccess.file_exists(_store.path_of(0) + SaveStore.BACKUP_SUFFIX), "sem cópia")
	assert_eq(_store.read(0, problems).saved_at, 200, "e vale o novo")
	assert_true(_store.erase(0), "apaga")
	assert_false(_store.has(0), "e o espaço fica vazio")
	assert_eq(_store.write(5, _game(1, 1)), "Espaço inválido.", "só existem 3 espaços")


# Se o jogo fechou depois de o save antigo virar cópia e antes de o novo tomar o lugar, a
# cópia volta; e apagar o espaço leva a cópia junto, para ela não ressuscitar o save.
func test_a_lone_backup_comes_back() -> void:
	_store.write(0, _game(100, 2))
	var path := _store.path_of(0)
	DirAccess.rename_absolute(path, path + SaveStore.BACKUP_SUFFIX)
	assert_true(_store.has(0), "a cópia de segurança volta a ser o save")
	assert_eq(_store.read(0, PackedStringArray()).saved_at, 100, "com o que tinha")
	_write_text(path + SaveStore.BACKUP_SUFFIX, "{}")
	assert_true(_store.erase(0), "apaga")
	assert_false(_store.has(0), "e a cópia não volta no lugar")
	assert_false(FileAccess.file_exists(path + SaveStore.BACKUP_SUFFIX), "nem sobra")


func test_latest_is_the_newest_save() -> void:
	assert_eq(_store.latest(), -1, "sem saves, nenhum")
	_store.write(0, _game(300, 1))
	_store.write(2, _game(500, 1))
	_store.write(1, _game(400, 1))
	assert_eq(_store.latest(), 2, "o mais novo pela data gravada")


func test_broken_files_are_refused() -> void:
	DirAccess.make_dir_recursive_absolute(TestSaves.SLOTS)
	_write_text(_store.path_of(0), "{isto não é json")
	var problems := PackedStringArray()
	assert_eq(_store.read(0, problems), null, "JSON quebrado é recusado")
	assert_eq(_store.summary(0), "ilegível", "e a lista diz isso")
	_write_text(_store.path_of(1), "x".repeat(SaveStore.MAX_FILE_BYTES + 1))
	problems.clear()
	assert_eq(_store.read(1, problems), null, "arquivo grande demais também")
	assert_eq(problems[0], "arquivo grande demais", "com o motivo")


func test_export_and_import() -> void:
	_store.write(0, _game(100, 4))
	var problems := PackedStringArray()
	var path := _store.export_slot(0, problems)
	assert_true(path.ends_with("fragmentos_espaco_1.json"), "exporta com um nome claro")
	_write_text(TestSaves.EXPORTS.path_join("../fora.json"), "{}")
	_write_text(TestSaves.EXPORTS.path_join("nome estranho;.json"), "{}")
	_write_text(TestSaves.EXPORTS.path_join("leia-me.txt"), "oi")
	assert_eq(
		_store.import_names(),
		PackedStringArray(["fragmentos_espaco_1.json"]),
		"a lista só tem os .json de nome simples da pasta"
	)
	assert_eq(_store.import_into("fragmentos_espaco_1.json", 2, problems), "", "importa")
	assert_eq(_store.read(2, problems).level(), 4, "o espaço 3 recebe o save")
	assert_eq(
		_store.import_into("../fora.json", 1, problems),
		"Arquivo não encontrado na pasta de importação.",
		"nome fora da lista é recusado"
	)
	_write_text(TestSaves.EXPORTS.path_join("ruim.json"), '{"format": "outro"}')
	var failure := _store.import_into("ruim.json", 1, problems)
	assert_true(failure.begins_with("Arquivo recusado"), "um JSON que não é save é recusado")
	assert_false(_store.has(1), "e não grava nada")
	DirAccess.remove_absolute(TestSaves.EXPORTS.path_join("../fora.json"))


func test_import_accepts_copies_and_repeated_downloads() -> void:
	var save_text := JSON.stringify(_game(300, 2).to_dict())
	_write_text(TestSaves.EXPORTS.path_join("fragmentos_espaco_1 - Cópia.json"), save_text)
	_write_text(TestSaves.EXPORTS.path_join("fragmentos_espaco_1 (1).json"), save_text)
	_write_text(TestSaves.EXPORTS.path_join("SAVE.JSON"), save_text)
	_write_text(TestSaves.EXPORTS.path_join("leia-me.txt"), "oi")
	assert_eq(
		_store.import_names(),
		PackedStringArray(
			["SAVE.JSON", "fragmentos_espaco_1 (1).json", "fragmentos_espaco_1 - Cópia.json"]
		),
		"a cópia do Windows, o download repetido e a extensão em maiúsculas entram"
	)
	var problems := PackedStringArray()
	assert_eq(_store.import_into("fragmentos_espaco_1 - Cópia.json", 0, problems), "", "e importam")
	assert_eq(_store.read(0, problems).saved_at, 300, "com o save inteiro")


func test_export_knows_when_the_file_is_already_there() -> void:
	_store.write(0, _game(100, 1))
	assert_false(_store.export_exists(0), "nada exportado ainda")
	var problems := PackedStringArray()
	_store.export_slot(0, problems)
	assert_true(_store.export_exists(0), "depois de exportar, o arquivo está na pasta")
	assert_false(_store.export_exists(1), "o de outro espaço não")
	assert_false(_store.export_exists(7), "nem um espaço que não existe")


func _game(saved_at: int, level: int) -> SaveGame:
	var game := SaveGame.new()
	game.saved_at = saved_at
	var evolution := EvolutionState.new()
	while evolution.level < level:
		evolution.gain_xp(evolution.xp_to_next())
	game.evolution = evolution.to_dict()
	return game


func _write_text(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
