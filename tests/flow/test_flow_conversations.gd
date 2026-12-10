extends StoryCase
## Um canal só para as falas da história, no estilo de Silksong: toda fala é uma conversa na
## caixa de diálogo, que para o jogo; o roteiro do lugar só segue depois dela; comentários de
## objetos e portas viram conversa na hora da interação; e não sobra nenhum balão de fala
## nem chamado de fundo no código.

const HALL: PackedScene = preload("res://src/places/predio_cerco.tscn")
## Pastas com scripts do jogo e dos testes, onde não pode sobrar o sistema de balões.
const SCRIPT_DIRS: PackedStringArray = ["res://src", "res://tests"]
## Os arquivos dos sistemas retirados.
const REMOVED_FILES: PackedStringArray = [
	"res://src/ui/speech_bubble.gd", "res://src/world/guide_call.gd"
]


func test_a_place_says_and_its_script_waits() -> void:
	var level := await _hall()
	var steps := PackedStringArray()
	var scene := func() -> void:
		steps.append("antes")
		await level.say([level.you("Um."), level.from(&"lia", "Dois."), level.line("", "(Três.)")])
		steps.append("depois")
	scene.call()
	assert_true(level.dialogue_box.is_open(), "a fala do roteiro abre a caixa na hora")
	assert_true(tree.paused, "e o jogo para")
	assert_eq(shown_line(level), "Você: Um.", "com o mesmo rótulo dos arquivos de diálogo")
	await frames(30)
	assert_eq(steps, PackedStringArray(["antes"]), "o roteiro espera a conversa")
	var lines := await read_dialogue(level)
	assert_eq(lines, PackedStringArray(["Você: Um.", "Lia: Dois.", "(Três.)"]), "uma por vez")
	await frames(1)
	assert_eq(steps, PackedStringArray(["antes", "depois"]), "e só depois o roteiro segue")
	assert_false(tree.paused, "com o jogo de volta")


func test_a_line_of_someone_missing_is_left_out() -> void:
	var level := await _hall()
	var nobody := level.from(&"ninguem", "Some.")
	assert_true(nobody == null, "quem não está no grupo não fala")
	assert_eq(level.from(&"ninguem", "Fico.", true).speaker, "Você", "ou fala o protagonista")
	level.say([nobody, level.you("Só esta.")])
	assert_eq(await read_dialogue(level), PackedStringArray(["Você: Só esta."]), "a nula sai")


func test_an_object_in_a_place_comments_in_the_box() -> void:
	var level := await _hall()
	var door := level.piece("Porta202") as PointOfInterest
	var lines := await use(level, door)
	assert_true(lines.size() >= 1, "olhar a porta abre uma conversa")
	assert_eq(lines[0], "Você: Não.", "com o comentário de quem olhou")
	assert_false(level.dialogue_box.is_open(), "que fecha quando lida")
	assert_false(tree.paused, "e devolve o jogo")


func test_the_speech_bubbles_are_gone() -> void:
	var banned := ["Speech" + "Bubble", "Guide" + "Call", "say" + "_on("]
	for global_class: Dictionary in ProjectSettings.get_global_class_list():
		var name := String(global_class.get("class", ""))
		assert_false(banned.has(name), "a classe %s não existe mais" % name)
	for path: String in REMOVED_FILES:
		assert_false(FileAccess.file_exists(path), "%s foi apagado" % path)
	var found := PackedStringArray()
	for dir_path: String in SCRIPT_DIRS:
		_find_in_scripts(dir_path, banned, found)
	assert_eq(found, PackedStringArray(), "nenhum script usa balão de fala ou chamado de fundo")
	var npc := Npc.new()
	assert_false(npc.has_method("say"), "um NPC não fala sozinho por cima da cena")
	npc.free()


# O corredor do cerco, com o grupo, depois da conversa da chegada.
func _hall() -> GameLevel:
	Story.state.set_flag(&"grupo_caio")
	Story.state.set_flag(&"grupo_lia")
	var level := open_level(HALL)
	await frames(2)
	await read_dialogue(level)
	await frames(1)
	return level


# Junta em `found` os scripts de `dir_path` (e das subpastas) que citam algum de `words`.
func _find_in_scripts(dir_path: String, words: Array, found: PackedStringArray) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		assert_true(false, "a pasta %s abre" % dir_path)
		return
	for sub: String in dir.get_directories():
		_find_in_scripts(dir_path.path_join(sub), words, found)
	for file_name: String in dir.get_files():
		if not file_name.ends_with(".gd"):
			continue
		var path := dir_path.path_join(file_name)
		var text := FileAccess.get_file_as_string(path)
		for word: String in words:
			if text.contains(word):
				found.append("%s (%s)" % [path, word])
