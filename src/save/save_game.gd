class_name SaveGame
extends RefCounted
## Um jogo salvo (RF11): o que o protagonista e o grupo levam, a evolução, a história, o
## objetivo, os pontos de descanso descobertos e onde o grupo estava.
##
## Só dados: cada parte fica no formato de tipos simples que a própria classe dela grava
## (`StoryState`, `EvolutionState`, `Survivor`...), já conferida e normalizada por
## `from_dict`. Quem aplica no mundo é o `SaveDirector`.
##
## O que não é salvo nesta versão: infectados (a leva volta inteira) e itens largados no
## chão.

const FORMAT: String = "fragmentos-save"
const VERSION: int = 1
const MAX_PLACE_LENGTH: int = 60
const MAX_POINTS: int = 64
const MAX_MEMBERS: int = 8
## Um ano de jogo, em segundos: um tempo maior que isso é dado corrompido.
const MAX_PLAYTIME: float = 31536000.0
const MEMBER_KEYS: Array[String] = ["health", "injuries", "backpack", "core"]

## Quando foi salvo, em segundos desde 1970 (UTC).
var saved_at: int = 0
var playtime: float = 0.0
## RF10.1: morrer apaga o save.
var permadeath: bool = false
## Onde foi salvo, para a lista de espaços ("Sala de testes, Fogueira").
var place: String = ""
## O lugar (`Places`) onde o grupo estava.
var level_id: StringName = Places.START
## Só na troca de lugar, nunca no disco: a entrada (`EntryPoint`) onde o grupo aparece.
var entry: StringName = &""
## O ponto de descanso onde foi salvo, ou vazio num save automático fora de um.
var rest_point: StringName = &""
## Onde o protagonista estava, em metros. Vale quando não há ponto de descanso.
var position_m: Vector2 = Vector2.ZERO
## Os pontos de descanso já descobertos (SB12).
var discovered: Array[StringName] = []
var story: Dictionary = {}
var objective: Dictionary = {}
var evolution: Dictionary = {}
var quick_slots: Array[String] = []
## A ficha de cada pessoa do grupo (`Survivor.to_dict`), com o protagonista primeiro.
var members: Array[Dictionary] = []


## O nível salvo, para a lista de espaços.
func level() -> int:
	return JsonValues.whole(evolution.get("level"), 1)


## "Nível 3 · Sala de testes, Fogueira · 12 min".
func summary() -> String:
	var minutes := int(playtime / 60.0)
	var time := "%d min" % minutes if minutes < 60 else "%d h %02d" % [minutes / 60, minutes % 60]
	var parts := PackedStringArray(["Nível %d" % level()])
	if not place.is_empty():
		parts.append(place)
	parts.append(time)
	if permadeath:
		parts.append("permadeath")
	return " · ".join(parts)


## Copia o jogo para um dicionário de tipos simples, pronto para virar JSON.
func to_dict() -> Dictionary:
	var points: Array[String] = []
	for point: StringName in discovered:
		points.append(String(point))
	return {
		"format": FORMAT,
		"version": VERSION,
		"saved_at": saved_at,
		"playtime": playtime,
		"permadeath": permadeath,
		"place": place,
		"level": String(level_id),
		"rest_point": String(rest_point),
		"position": [position_m.x, position_m.y],
		"discovered": points,
		"story": story,
		"objective": objective,
		"evolution": evolution,
		"quick_slots": quick_slots,
		"members": members,
	}


## Monta um jogo salvo a partir de um dicionário lido do disco. Devolve `null`, com o motivo
## em `problems`, se ele não é um save deste jogo ou é de uma versão mais nova. Os outros
## problemas não impedem o carregamento: o campo volta ao seguro e o motivo fica em
## `problems`.
static func from_dict(data: Dictionary, problems: PackedStringArray) -> SaveGame:
	if data.get("format") != FORMAT:
		problems.append("não é um save do Fragmentos")
		return null
	var version := JsonValues.whole(data.get("version"), -1)
	if version < 1 or version > VERSION:
		problems.append("versão de save não suportada (%d)" % version)
		return null
	var game := SaveGame.new()
	game.saved_at = maxi(JsonValues.whole(data.get("saved_at"), 0), 0)
	game.playtime = clampf(JsonValues.number(data.get("playtime"), 0.0), 0.0, MAX_PLAYTIME)
	game.permadeath = data.get("permadeath") == true
	game.place = JsonValues.text(data.get("place"), MAX_PLACE_LENGTH)
	game.level_id = _level(data, problems)
	game.rest_point = StringName(JsonValues.text(data.get("rest_point"), 64))
	game.position_m = _vector(data.get("position"), problems)
	game.discovered = _points(data.get("discovered"), problems)
	game.story = StoryState.from_dict(_section(data, "story", problems), problems).to_dict()
	var saved_objective := Objective.from_dict(_section(data, "objective", problems), problems)
	game.objective = Objective.to_dict(saved_objective)
	var state := EvolutionState.from_dict(_section(data, "evolution", problems), problems)
	game.evolution = state.to_dict()
	game.quick_slots = _texts(data.get("quick_slots"), QuickSlots.COUNT, problems)
	game.members = _members(data.get("members"), problems)
	return game


# Um save sem lugar é de antes dos lugares existirem: foi feito na sala de testes.
static func _level(data: Dictionary, problems: PackedStringArray) -> StringName:
	if not data.has("level"):
		return Places.TEST_ROOM
	var level := StringName(JsonValues.text(data.get("level"), 64))
	if Places.has(level):
		return level
	problems.append("lugar desconhecido '%s'; o jogo volta ao começo" % level)
	return Places.START


static func _section(data: Dictionary, key: String, problems: PackedStringArray) -> Dictionary:
	var value: Variant = data.get(key)
	if value is Dictionary:
		return value as Dictionary
	problems.append("'%s' ausente ou inválido" % key)
	return {}


static func _vector(value: Variant, problems: PackedStringArray) -> Vector2:
	var pair := value as Array if value is Array else []
	if pair.size() == 2:
		var x := JsonValues.number(pair[0], NAN)
		var y := JsonValues.number(pair[1], NAN)
		if is_finite(x) and is_finite(y):
			return Vector2(x, y)
	problems.append("posição inválida")
	return Vector2.ZERO


static func _points(value: Variant, problems: PackedStringArray) -> Array[StringName]:
	var points: Array[StringName] = []
	for text: String in _texts(value, MAX_POINTS, problems):
		var point := StringName(text)
		if point != &"" and not points.has(point):
			points.append(point)
	return points


static func _texts(value: Variant, limit: int, problems: PackedStringArray) -> Array[String]:
	var texts: Array[String] = []
	if not value is Array or (value as Array).size() > limit:
		problems.append("lista inválida ou longa demais")
		return texts
	for entry: Variant in value as Array:
		texts.append(JsonValues.text(entry, 64))
	return texts


# Só os campos conhecidos de cada ficha seguem; quem confere os valores é
# `Survivor.restore`, ao aplicar.
static func _members(value: Variant, problems: PackedStringArray) -> Array[Dictionary]:
	var records: Array[Dictionary] = []
	if not value is Array or (value as Array).size() > MAX_MEMBERS:
		problems.append("grupo inválido")
		return records
	for entry: Variant in value as Array:
		var record := entry as Dictionary if entry is Dictionary else {}
		var id := JsonValues.text(record.get("id"), 64)
		if id.is_empty():
			problems.append("ficha do grupo inválida ignorada")
			continue
		var kept := {"id": id}
		for key: String in MEMBER_KEYS:
			if record.has(key):
				kept[key] = record[key]
		records.append(kept)
	return records
