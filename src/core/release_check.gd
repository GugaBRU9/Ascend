class_name ReleaseCheck
extends Node
## A autoverificação do jogo exportado: `Fragmentos --verificar` (ou `-- --verificar`
## pelo editor) abre cada lugar por alguns quadros e lê todos os diálogos, receitas,
## itens, habilidades e missões. No fim escreve "VERIFICAÇÃO: OK" ou a lista dos problemas
## e fecha o jogo com o código 0 (tudo certo) ou 1.
##
## Serve para conferir o executável de cada sistema sem o editor: um arquivo que ficou fora
## do pacote ou uma cena que não abre aparece aqui. Não grava nada: os lugares abrem sem
## salvar e a história volta ao começo depois de cada um.

const ARGUMENT: String = "--verificar"
## Quadros que cada lugar fica aberto (meio segundo).
const FRAMES_PER_PLACE: int = 30
const DIALOGUE_DIR: String = "res://data/dialogues"
const CRAFT_BOOKS: Array[String] = ["cozinha"]

var _problems: PackedStringArray = PackedStringArray()


## Diz se o jogo foi aberto pedindo a autoverificação.
static func requested() -> bool:
	return OS.get_cmdline_user_args().has(ARGUMENT) or OS.get_cmdline_args().has(ARGUMENT)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var errors_before := GameLog.errors_logged
	_check_data()
	var places := 0
	for place: StringName in Places.SCENES:
		if await _check_place(place):
			places += 1
	var logged := GameLog.errors_logged - errors_before
	if logged > 0:
		_problems.append("%d erros no log durante a verificação" % logged)
	if _problems.is_empty():
		print("VERIFICAÇÃO: OK. %d lugares abertos e todos os dados lidos." % places)
		GameLog.info("verificacao", "Tudo certo: %d lugares." % places)
	else:
		print("VERIFICAÇÃO: FALHOU. %s." % "; ".join(_problems))
		GameLog.error("verificacao", "; ".join(_problems))
	get_tree().quit(0 if _problems.is_empty() else 1)


# Lê tudo o que fica em arquivo de dados: um arquivo que faltou no pacote vira problema.
func _check_data() -> void:
	var dialogues := DirAccess.get_files_at(DIALOGUE_DIR)
	var read := 0
	for file_name: String in dialogues:
		if not file_name.ends_with(".json"):
			continue
		var problems := PackedStringArray()
		if DialogueLoader.load_named(file_name.get_basename(), problems) == null:
			_problems.append("diálogo %s: %s" % [file_name, ", ".join(problems)])
		read += 1
	if read == 0:
		_problems.append("nenhum diálogo em %s" % DIALOGUE_DIR)
	for book: String in CRAFT_BOOKS:
		var problems := PackedStringArray()
		if CraftBook.load_named(book, problems) == null:
			_problems.append("receitas %s: %s" % [book, ", ".join(problems)])
	if ItemCatalog.all().is_empty():
		_problems.append("nenhum item no catálogo")
	if AbilityCatalog.all().is_empty():
		_problems.append("nenhuma habilidade no catálogo")
	if QuestLog.all().is_empty():
		_problems.append("nenhuma missão")


# Abre o lugar no mundo por meio segundo, como a troca de lugar faz, e o tira de novo.
func _check_place(place: StringName) -> bool:
	var scene := load(Places.path_of(place)) as PackedScene
	if scene == null:
		_problems.append("lugar %s não abre" % place)
		return false
	var level := scene.instantiate()
	if level is GameLevel:
		(level as GameLevel).acts_on_travel = false
	get_tree().root.add_child(level)
	for _frame: int in FRAMES_PER_PLACE:
		await get_tree().physics_frame
	level.queue_free()
	await get_tree().process_frame
	GamePause.reset()
	get_tree().paused = false
	Engine.time_scale = 1.0
	Story.reset()
	Session.reset()
	return true
