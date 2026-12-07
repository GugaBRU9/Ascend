class_name QuestLog
extends RefCounted
## As missões que o jogo conhece e em que pé cada uma está na história (RF02 e RF03.4). A
## aba Diário mostra as começadas, com o passo atual, e as concluídas.
##
## Como no `ItemCatalog`, a lista de arquivos é fixa, para valer igual no projeto e no jogo
## exportado. Um arquivo ausente ou inválido fica de fora, com o motivo no log.

enum Status { NOT_STARTED, ACTIVE, DONE }

const PATHS: Array[String] = [
	"res://data/quests/mercado.tres",
	"res://data/quests/insulina.tres",
	"res://data/quests/bateria.tres",
	"res://data/quests/escola.tres",
]
const DONE_TEXT: String = "concluída"

static var _quests: Array[QuestData] = []
static var _loaded: bool = false


## Todas as missões, na ordem da lista: a principal primeiro.
static func all() -> Array[QuestData]:
	_ensure_loaded()
	return _quests


## A missão com este `id`, ou `null`. O(n), com n missões (poucas).
static func find(id: StringName) -> QuestData:
	for quest: QuestData in all():
		if quest.id == id:
			return quest
	return null


static func status(quest: QuestData, state: StoryState) -> Status:
	if quest == null or state == null or not state.has_flag(quest.start_flag):
		return Status.NOT_STARTED
	var last := StringName(quest.step_flags[quest.step_flags.size() - 1])
	return Status.DONE if state.has_flag(last) else Status.ACTIVE


## O texto do primeiro passo ainda não concluído; vazio se a missão terminou ou não começou.
static func current_step(quest: QuestData, state: StoryState) -> String:
	if status(quest, state) != Status.ACTIVE:
		return ""
	for index: int in quest.step_flags.size():
		if not state.has_flag(StringName(quest.step_flags[index])):
			return quest.step_texts[index]
	return ""


## Quantas missões secundárias o jogo tem.
static func side_total() -> int:
	var count := 0
	for quest: QuestData in all():
		if not quest.main:
			count += 1
	return count


## Quantas missões secundárias já terminaram.
static func side_done(state: StoryState) -> int:
	var count := 0
	for quest: QuestData in all():
		if not quest.main and status(quest, state) == Status.DONE:
			count += 1
	return count


## As linhas do Diário: as missões começadas, com o passo atual, e as concluídas. O(n·p),
## com n missões e p passos.
static func journal_lines(state: StoryState) -> PackedStringArray:
	var lines := PackedStringArray()
	for quest: QuestData in all():
		var kind := "História" if quest.main else "Secundária"
		match status(quest, state):
			Status.ACTIVE:
				lines.append("  %s · %s: %s" % [kind, quest.title, current_step(quest, state)])
			Status.DONE:
				lines.append("  %s · %s (%s)" % [kind, quest.title, DONE_TEXT])
	return lines


## Volta a ler os arquivos na próxima consulta (para os testes).
static func reload() -> void:
	_loaded = false
	_quests.clear()


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var seen: Dictionary = {}
	for path: String in PATHS:
		var quest := load(path) as QuestData if ResourceLoader.exists(path) else null
		if quest == null:
			GameLog.error("missoes", "Missão ausente ou com o tipo errado: %s." % path)
			continue
		var problems := quest.validate()
		if seen.has(quest.id):
			problems.append("id repetido")
		if not problems.is_empty():
			GameLog.error("missoes", "%s ignorada: %s." % [path, "; ".join(problems)])
			continue
		seen[quest.id] = true
		_quests.append(quest)
