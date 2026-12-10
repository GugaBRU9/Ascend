class_name CraftBook
extends RefCounted
## As regras de um conjunto de estações de crafting comum (CR05, CR09 a CR11), lidas de
## um arquivo JSON de `data/crafting` e conferidas por inteiro antes de valer.
##
## Não há lista de receitas na tela (CR05): o jogador tenta, e `evaluate` diz o que sai.
## O arquivo é só dado: nada nele é executado, e qualquer campo desconhecido, tipo errado,
## estação ou item que não existe faz o arquivo ser recusado. Formato:
##
##     {"id": "cozinha", "fallback_line": "...",
##      "stations": {"fogao": {"name": "Fogão", "tool": "frigideira",
##                             "empty_line": "...", "missing_tool_line": "..."}},
##      "rules": [{"id": "ovo_frito", "stations": ["fogao"], "exact": ["ovo"],
##                 "result": "ovo_frito", "line": "...", "flag": "marco"},
##                {"id": "cafe", "stations": ["fogao"], "contains": ["pote_cafe"],
##                 "line": "..."}]}
##
## A ordem de decisão é fixa: seleção vazia, regras `contains`, falta de ferramenta, regras
## `exact` na ordem do arquivo e, por fim, a fala padrão.

const BOOK_DIR: String = "res://data/crafting/"
const MAX_FILE_BYTES: int = 200_000
const MAX_RULES: int = 400
const MAX_PATTERN: int = 4
const MAX_TEXT_LENGTH: int = 200
const BOOK_KEYS: Array[String] = ["id", "stations", "fallback_line", "rules"]
const STATION_KEYS: Array[String] = ["name", "tool", "empty_line", "missing_tool_line"]
const RULE_KEYS: Array[String] = ["id", "stations", "contains", "exact", "result", "line", "flag"]

static var _cache: Dictionary = {}

var id: StringName
var fallback_line: String = ""
var stations: Dictionary = {}
var rules: Array[CraftRule] = []

var _problems: PackedStringArray = PackedStringArray()


## O livro `name` de `data/crafting`, lido uma vez só. `null`, com os problemas no log,
## se o arquivo não existe ou foi recusado.
static func named(name: String) -> CraftBook:
	if _cache.has(name):
		return _cache[name] as CraftBook
	var problems := PackedStringArray()
	var book := load_named(name, problems)
	if book == null:
		GameLog.error("crafting", "Receitas '%s' recusadas: %s." % [name, "; ".join(problems)])
	_cache[name] = book
	return book


## Lê o livro `name` (sem extensão). `problems` recebe o que foi encontrado.
static func load_named(
	name: String, problems: PackedStringArray = PackedStringArray()
) -> CraftBook:
	if not name.is_valid_filename() or name.contains("."):
		problems.append("nome de livro inválido: '%s'" % name)
		return null
	var path := BOOK_DIR + name + ".json"
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		problems.append("não foi possível abrir %s" % path)
		return null
	if file.get_length() > MAX_FILE_BYTES:
		problems.append("%s passa do tamanho máximo" % path)
		return null
	return parse(file.get_as_text(), problems)


## Monta o livro a partir do texto JSON. `null` se houver qualquer problema.
static func parse(text: String, problems: PackedStringArray = PackedStringArray()) -> CraftBook:
	var json := JSON.new()
	if json.parse(text) != OK:
		problems.append(
			"JSON inválido na linha %d: %s" % [json.get_error_line(), json.get_error_message()]
		)
		return null
	var book := CraftBook.new()
	book._read(json.data)
	problems.append_array(book._problems)
	return book if book._problems.is_empty() else null


func station(station_id: StringName) -> CraftStationInfo:
	return stations.get(station_id) as CraftStationInfo


## Diz o que sai de juntar `selection` na estação `station_id`. `tool_available` diz se a
## ferramenta da estação está numa mochila do grupo. Não muda nada. O(r·k!), com r regras
## e k itens na seleção (até 4).
func evaluate(
	station_id: StringName, selection: Array[ItemData], tool_available: bool
) -> CraftOutcome:
	var outcome := CraftOutcome.new()
	var info := station(station_id)
	if info == null:
		outcome.line = fallback_line
		return outcome
	var ingredients: Array[ItemData] = []
	var tool_selected := false
	for item: ItemData in selection:
		if info.needs_tool() and item.id == info.tool:
			tool_selected = true
		else:
			ingredients.append(item)
	if ingredients.is_empty():
		outcome.kind = CraftOutcome.Kind.EMPTY
		outcome.line = info.empty_line
		return outcome
	for rule: CraftRule in rules:
		if rule.match_kind == CraftRule.Match.CONTAINS and rule.applies_to(station_id):
			if _contains_any(rule.pattern, ingredients):
				return _from_rule(outcome, rule, ingredients)
	if info.needs_tool() and not (tool_available or tool_selected):
		outcome.kind = CraftOutcome.Kind.NEEDS_TOOL
		outcome.line = info.missing_tool_line
		return outcome
	for rule: CraftRule in rules:
		if rule.match_kind == CraftRule.Match.EXACT and rule.applies_to(station_id):
			if _matches_exactly(rule.pattern, ingredients):
				return _from_rule(outcome, rule, ingredients)
	outcome.line = fallback_line
	outcome.consumes = _consumable(ingredients)
	outcome.can_waste = true
	return outcome


func _from_rule(
	outcome: CraftOutcome, rule: CraftRule, ingredients: Array[ItemData]
) -> CraftOutcome:
	outcome.rule = rule
	outcome.line = rule.line
	outcome.consumes = _consumable(ingredients)
	if rule.is_recipe():
		outcome.kind = CraftOutcome.Kind.MADE
		outcome.result = ItemCatalog.find(rule.result)
	else:
		# Uma recusa por conter um item (o pote vazio, a frigideira no balcão) não é uma
		# tentativa: nada se perde. Uma combinação errada é.
		outcome.can_waste = rule.match_kind == CraftRule.Match.EXACT
	return outcome


static func _consumable(ingredients: Array[ItemData]) -> Array[ItemData]:
	var result: Array[ItemData] = []
	for item: ItemData in ingredients:
		if not item.is_tool:
			result.append(item)
	return result


static func _contains_any(pattern: PackedStringArray, ingredients: Array[ItemData]) -> bool:
	for token: String in pattern:
		for item: ItemData in ingredients:
			if CraftRule.token_matches(token, item):
				return true
	return false


# Cada item da seleção precisa ocupar um lugar diferente do padrão. Busca com volta atrás.
static func _matches_exactly(pattern: PackedStringArray, ingredients: Array[ItemData]) -> bool:
	if pattern.size() != ingredients.size():
		return false
	var used: Array[bool] = []
	used.resize(pattern.size())
	used.fill(false)
	return _assign(pattern, ingredients, 0, used)


static func _assign(
	pattern: PackedStringArray, ingredients: Array[ItemData], index: int, used: Array[bool]
) -> bool:
	if index >= ingredients.size():
		return true
	for slot: int in pattern.size():
		if used[slot] or not CraftRule.token_matches(pattern[slot], ingredients[index]):
			continue
		used[slot] = true
		if _assign(pattern, ingredients, index + 1, used):
			return true
		used[slot] = false
	return false


func _read(data: Variant) -> void:
	if not data is Dictionary:
		_problems.append("o arquivo precisa ser um objeto")
		return
	var root := data as Dictionary
	_check_keys(root, BOOK_KEYS, "livro")
	id = StringName(_text(root, "id", "livro", true))
	fallback_line = _text(root, "fallback_line", "livro", true)
	var raw_stations: Variant = root.get("stations")
	if not raw_stations is Dictionary or (raw_stations as Dictionary).is_empty():
		_problems.append("'stations' precisa ser um objeto com pelo menos uma estação")
	else:
		for key: Variant in raw_stations:
			_read_station(key, (raw_stations as Dictionary)[key])
	var raw_rules: Variant = root.get("rules")
	if not raw_rules is Array or (raw_rules as Array).size() > MAX_RULES:
		_problems.append("'rules' precisa ser uma lista de até %d regras" % MAX_RULES)
		return
	var seen := {}
	for entry: Variant in raw_rules:
		var rule := _read_rule(entry)
		if rule == null:
			continue
		if seen.has(rule.id):
			_problems.append("regra repetida: %s" % rule.id)
		seen[rule.id] = true
		rules.append(rule)


func _read_station(key: Variant, value: Variant) -> void:
	if not key is String or not value is Dictionary:
		_problems.append("estação inválida")
		return
	var where := "estação %s" % key
	var entry := value as Dictionary
	_check_keys(entry, STATION_KEYS, where)
	var info := CraftStationInfo.new()
	info.id = StringName(key as String)
	info.display_name = _text(entry, "name", where, true)
	info.tool = StringName(_text(entry, "tool", where, false))
	info.empty_line = _text(entry, "empty_line", where, true)
	info.missing_tool_line = _text(entry, "missing_tool_line", where, info.needs_tool())
	if info.needs_tool() and ItemCatalog.find(info.tool) == null:
		_problems.append("%s: ferramenta desconhecida '%s'" % [where, info.tool])
	stations[info.id] = info


func _read_rule(entry: Variant) -> CraftRule:
	if not entry is Dictionary:
		_problems.append("regra inválida")
		return null
	var raw := entry as Dictionary
	var rule := CraftRule.new()
	rule.id = StringName(_text(raw, "id", "regra", true))
	var where := "regra %s" % rule.id
	_check_keys(raw, RULE_KEYS, where)
	rule.stations = _strings(raw, "stations", where)
	for station_id: String in rule.stations:
		if not stations.has(StringName(station_id)):
			_problems.append("%s: estação desconhecida '%s'" % [where, station_id])
	if raw.has("contains") == raw.has("exact"):
		_problems.append("%s: use 'contains' ou 'exact', um dos dois" % where)
		return null
	rule.match_kind = CraftRule.Match.CONTAINS if raw.has("contains") else CraftRule.Match.EXACT
	rule.pattern = _strings(raw, "contains" if raw.has("contains") else "exact", where)
	for token: String in rule.pattern:
		if not token.begins_with(CraftRule.TAG_PREFIX) and ItemCatalog.find(token) == null:
			_problems.append("%s: item desconhecido '%s'" % [where, token])
	rule.result = StringName(_text(raw, "result", where, false))
	rule.line = _text(raw, "line", where, not rule.is_recipe())
	rule.flag = StringName(_text(raw, "flag", where, false))
	if rule.is_recipe() and ItemCatalog.find(rule.result) == null:
		_problems.append("%s: resultado desconhecido '%s'" % [where, rule.result])
	if rule.is_recipe() and rule.match_kind == CraftRule.Match.CONTAINS:
		_problems.append("%s: uma regra 'contains' não faz item" % where)
	return rule


func _check_keys(entry: Dictionary, allowed: Array[String], where: String) -> void:
	for key: Variant in entry:
		if not key is String or not allowed.has(key as String):
			_problems.append("%s: campo desconhecido '%s'" % [where, key])


func _text(entry: Dictionary, key: String, where: String, required: bool) -> String:
	var value: Variant = entry.get(key, "")
	if not value is String:
		_problems.append("%s: '%s' precisa ser texto" % [where, key])
		return ""
	var text := (value as String).strip_edges()
	if required and text.is_empty():
		_problems.append("%s: falta '%s'" % [where, key])
	if text.length() > MAX_TEXT_LENGTH:
		_problems.append("%s: '%s' é longo demais" % [where, key])
	return text


func _strings(entry: Dictionary, key: String, where: String) -> PackedStringArray:
	var result := PackedStringArray()
	var value: Variant = entry.get(key)
	if not value is Array or (value as Array).is_empty() or (value as Array).size() > MAX_PATTERN:
		_problems.append("%s: '%s' precisa ser uma lista de 1 a %d" % [where, key, MAX_PATTERN])
		return result
	for item: Variant in value:
		if not item is String or (item as String).strip_edges().is_empty():
			_problems.append("%s: '%s' só aceita textos" % [where, key])
			continue
		result.append(item as String)
	return result
