class_name DialogueLoader
extends RefCounted
## Lê um diálogo de um arquivo JSON de `data/dialogues` e o confere por inteiro antes de
## entregá-lo (RF14.3 e RF14.4).
##
## O arquivo é só dado: nada nele é executado. Qualquer campo desconhecido, tipo errado,
## trecho que não existe, escolha com mais de 4 opções ou sequência de trechos que volta
## para si mesma sem passar por uma escolha faz o arquivo ser recusado, com a lista dos
## problemas. Formato:
##
##     {"id": "nome", "start": "trecho", "nodes": {"trecho": {
##         "lines": [{"speaker": "Caio", "text": "...", "requires": {...}}],
##         "choices": [{"id": "x", "text": "...", "next": "outro", "requires": {...},
##                      "effects": {...}}],
##         "next": "outro", "effects": {...}}}}
##
## `requires` aceita "flags", "not_flags", "trust_at_least", "trust_at_most" (companheiro ->
## "baixa", "neutra" ou "alta") e "chose" (pares [diálogo, escolha]). `effects` aceita
## "set_flags", "clear_flags" e "trust" (companheiro -> inteiro).

const DIALOGUE_DIR: String = "res://data/dialogues/"
const MAX_CHOICES: int = 4
const MAX_NODES: int = 500
const MAX_TEXT_LENGTH: int = 400
const MAX_FILE_BYTES: int = 1_000_000
const SCRIPT_KEYS: Array[String] = ["id", "start", "nodes"]
const NODE_KEYS: Array[String] = ["lines", "choices", "next", "effects"]
const LINE_KEYS: Array[String] = ["speaker", "text", "requires"]
const CHOICE_KEYS: Array[String] = ["id", "text", "next", "requires", "effects"]
const CONDITION_KEYS: Array[String] = [
	"flags", "not_flags", "trust_at_least", "trust_at_most", "chose"
]
const EFFECT_KEYS: Array[String] = ["set_flags", "clear_flags", "trust"]

var _problems: PackedStringArray = PackedStringArray()


## Lê o diálogo `name` de `data/dialogues` (sem a extensão). Devolve `null` se o arquivo
## não existe ou tem problemas; `problems` recebe a lista do que foi encontrado.
static func load_named(
	name: String, problems: PackedStringArray = PackedStringArray()
) -> DialogueScript:
	if not name.is_valid_filename() or name.contains("."):
		problems.append("nome de diálogo inválido: '%s'" % name)
		return null
	var path := DIALOGUE_DIR + name + ".json"
	if not FileAccess.file_exists(path):
		problems.append("arquivo não encontrado: %s" % path)
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		problems.append("não foi possível abrir %s" % path)
		return null
	if file.get_length() > MAX_FILE_BYTES:
		problems.append("%s passa do tamanho máximo" % path)
		return null
	return parse(file.get_as_text(), problems)


## Monta um diálogo a partir do texto JSON. Devolve `null` se houver qualquer problema.
static func parse(
	text: String, problems: PackedStringArray = PackedStringArray()
) -> DialogueScript:
	var json := JSON.new()
	if json.parse(text) != OK:
		problems.append(
			"JSON inválido na linha %d: %s" % [json.get_error_line(), json.get_error_message()]
		)
		return null
	var loader := DialogueLoader.new()
	var dialogue := loader._read_script(json.data)
	problems.append_array(loader._problems)
	if not loader._problems.is_empty():
		return null
	return dialogue


func _read_script(data: Variant) -> DialogueScript:
	var dialogue := DialogueScript.new()
	if not data is Dictionary:
		_problems.append("a raiz do arquivo não é um objeto")
		return dialogue
	var root := data as Dictionary
	_check_keys(root, SCRIPT_KEYS, "diálogo")
	dialogue.id = StringName(_text(root, "id", "diálogo", true))
	dialogue.start = _text(root, "start", "diálogo", true)
	var nodes: Variant = root.get("nodes")
	if not nodes is Dictionary or (nodes as Dictionary).is_empty():
		_problems.append("'nodes' precisa ser um objeto com pelo menos um trecho")
		return dialogue
	if (nodes as Dictionary).size() > MAX_NODES:
		_problems.append("o diálogo tem mais de %d trechos" % MAX_NODES)
		return dialogue
	for node_id: Variant in nodes:
		if not node_id is String or (node_id as String).is_empty():
			_problems.append("nome de trecho inválido")
			continue
		dialogue.nodes[node_id] = _read_node(node_id as String, (nodes as Dictionary)[node_id])
	if not dialogue.start.is_empty() and not dialogue.has_node(dialogue.start):
		_problems.append("o trecho inicial '%s' não existe" % dialogue.start)
	_check_links(dialogue)
	return dialogue


func _read_node(node_id: String, data: Variant) -> DialogueNode:
	var node := DialogueNode.new()
	node.id = node_id
	var where := "trecho '%s'" % node_id
	if not data is Dictionary:
		_problems.append("%s não é um objeto" % where)
		return node
	var source := data as Dictionary
	_check_keys(source, NODE_KEYS, where)
	for entry: Variant in _list(source, "lines", where):
		node.lines.append(_read_line(entry, where))
	for entry: Variant in _list(source, "choices", where):
		node.choices.append(_read_choice(entry, where))
	if node.choices.size() > MAX_CHOICES:
		_problems.append("%s tem mais de %d opções (RF14.3)" % [where, MAX_CHOICES])
	node.next = _text(source, "next", where, false)
	if not node.choices.is_empty() and not node.next.is_empty():
		_problems.append("%s tem opções e 'next' ao mesmo tempo" % where)
	if node.lines.is_empty() and node.choices.is_empty() and node.next.is_empty():
		_problems.append("%s está vazio" % where)
	node.effect = _read_effect(source.get("effects"), where)
	return node


func _read_line(data: Variant, where: String) -> DialogueLine:
	var line := DialogueLine.new()
	if not data is Dictionary:
		_problems.append("fala que não é um objeto em %s" % where)
		return line
	var source := data as Dictionary
	_check_keys(source, LINE_KEYS, "fala em %s" % where)
	line.speaker = _text(source, "speaker", where, false)
	line.text = _text(source, "text", where, true)
	line.condition = _read_condition(source.get("requires"), where)
	return line


func _read_choice(data: Variant, where: String) -> DialogueChoice:
	var choice := DialogueChoice.new()
	if not data is Dictionary:
		_problems.append("opção que não é um objeto em %s" % where)
		return choice
	var source := data as Dictionary
	_check_keys(source, CHOICE_KEYS, "opção em %s" % where)
	choice.id = StringName(_text(source, "id", where, true))
	choice.text = _text(source, "text", where, true)
	choice.next = _text(source, "next", where, false)
	choice.condition = _read_condition(source.get("requires"), where)
	choice.effect = _read_effect(source.get("effects"), where)
	return choice


func _read_condition(data: Variant, where: String) -> DialogueCondition:
	if data == null:
		return null
	var condition := DialogueCondition.new()
	if not data is Dictionary:
		_problems.append("'requires' não é um objeto em %s" % where)
		return condition
	var source := data as Dictionary
	_check_keys(source, CONDITION_KEYS, "'requires' em %s" % where)
	condition.flags = _names(source, "flags", where)
	condition.not_flags = _names(source, "not_flags", where)
	condition.trust_at_least = _trust_levels(source, "trust_at_least", where)
	condition.trust_at_most = _trust_levels(source, "trust_at_most", where)
	for pair: Variant in _list(source, "chose", where):
		var names := pair as Array if pair is Array else []
		if names.size() != 2 or not names[0] is String or not names[1] is String:
			_problems.append("'chose' precisa de pares [diálogo, escolha] em %s" % where)
			continue
		condition.chose.append(PackedStringArray([names[0] as String, names[1] as String]))
	return condition


func _read_effect(data: Variant, where: String) -> DialogueEffect:
	if data == null:
		return null
	var effect := DialogueEffect.new()
	if not data is Dictionary:
		_problems.append("'effects' não é um objeto em %s" % where)
		return effect
	var source := data as Dictionary
	_check_keys(source, EFFECT_KEYS, "'effects' em %s" % where)
	effect.set_flags = _names(source, "set_flags", where)
	effect.clear_flags = _names(source, "clear_flags", where)
	var trust: Variant = source.get("trust", {})
	if not trust is Dictionary:
		_problems.append("'trust' não é um objeto em %s" % where)
		return effect
	for companion: Variant in trust:
		var delta: Variant = (trust as Dictionary)[companion]
		# O JSON só tem um tipo de número; um inteiro chega como real sem parte decimal.
		var whole := delta is int or (delta is float and float(delta) == floorf(float(delta)))
		var in_range := whole and absi(int(delta)) <= StoryState.TRUST_MAX
		if not companion is String or (companion as String).is_empty() or not in_range:
			_problems.append("mudança de confiança inválida em %s" % where)
			continue
		effect.trust[StringName(companion as String)] = int(delta)
	return effect


# Confere se todo 'next' leva a um trecho que existe e se nenhuma sequência de 'next'
# anda em círculo: sem uma escolha no caminho, o jogador ficaria preso na conversa.
# O(n²) nos trechos no pior caso, com n limitado a `MAX_NODES`; roda uma vez por arquivo.
func _check_links(dialogue: DialogueScript) -> void:
	for node_id: String in dialogue.nodes:
		var current := dialogue.node(node_id)
		var steps := 0
		while current != null and not current.next.is_empty() and steps <= dialogue.nodes.size():
			current = dialogue.node(current.next)
			steps += 1
		if steps > dialogue.nodes.size():
			_problems.append("a sequência que passa pelo trecho '%s' nunca termina" % node_id)
			break
	for node_id: String in dialogue.nodes:
		var node := dialogue.node(node_id)
		if not node.next.is_empty() and not dialogue.has_node(node.next):
			_problems.append("trecho '%s' leva a '%s', que não existe" % [node_id, node.next])
		for choice: DialogueChoice in node.choices:
			if not choice.next.is_empty() and not dialogue.has_node(choice.next):
				_problems.append(
					(
						"opção '%s' do trecho '%s' leva a '%s', que não existe"
						% [choice.id, node_id, choice.next]
					)
				)


func _check_keys(source: Dictionary, allowed: Array[String], where: String) -> void:
	for key: Variant in source:
		if not key is String or not allowed.has(key as String):
			_problems.append("campo desconhecido '%s' em %s" % [str(key), where])


# Lê um texto. Devolve vazio (e registra o problema) se o tipo está errado, se é longo
# demais ou se falta um texto obrigatório.
func _text(source: Dictionary, key: String, where: String, required: bool) -> String:
	if not source.has(key) or source[key] == null:
		if required:
			_problems.append("falta '%s' em %s" % [key, where])
		return ""
	var value: Variant = source[key]
	if not value is String:
		_problems.append("'%s' não é um texto em %s" % [key, where])
		return ""
	var text := value as String
	if text.length() > MAX_TEXT_LENGTH:
		_problems.append("'%s' passa de %d caracteres em %s" % [key, MAX_TEXT_LENGTH, where])
		return ""
	if required and text.strip_edges().is_empty():
		_problems.append("'%s' está vazio em %s" % [key, where])
	return text


func _list(source: Dictionary, key: String, where: String) -> Array:
	if not source.has(key) or source[key] == null:
		return []
	var value: Variant = source[key]
	if not value is Array:
		_problems.append("'%s' não é uma lista em %s" % [key, where])
		return []
	return value as Array


func _names(source: Dictionary, key: String, where: String) -> Array[StringName]:
	var names: Array[StringName] = []
	for entry: Variant in _list(source, key, where):
		if not entry is String or (entry as String).is_empty():
			_problems.append("nome inválido em '%s' de %s" % [key, where])
			continue
		names.append(StringName(entry as String))
	return names


func _trust_levels(source: Dictionary, key: String, where: String) -> Dictionary:
	var levels := {}
	if not source.has(key) or source[key] == null:
		return levels
	var value: Variant = source[key]
	if not value is Dictionary:
		_problems.append("'%s' não é um objeto em %s" % [key, where])
		return levels
	for companion: Variant in value:
		var level: Variant = (value as Dictionary)[companion]
		var known := level is String and StoryState.TRUST_LEVEL_NAMES.has(level)
		if not companion is String or (companion as String).is_empty() or not known:
			_problems.append("nível de confiança inválido em '%s' de %s" % [key, where])
			continue
		levels[StringName(companion as String)] = StoryState.TRUST_LEVEL_NAMES[level]
	return levels
