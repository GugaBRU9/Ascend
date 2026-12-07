class_name GameSettings
extends RefCounted
## As opções do jogo (UI03): vídeo (resolução, tela cheia e limite de FPS) e idioma.
##
## Só guarda e valida os valores; quem aplica na janela e grava em disco é o
## `SettingsStore`. Cada opção só aceita um valor das listas abaixo, então um arquivo
## mexido à mão nunca põe um valor estranho na engine.

const VERSION: int = 1
const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)
]
## Limites de quadros por segundo. Zero é sem limite.
const FPS_LIMITS: Array[int] = [30, 60, 120, 144, 0]
## Idiomas disponíveis (RNF06). O inglês entra na versão completa.
const LOCALES: Array[String] = ["pt_BR"]
const LOCALE_NAMES: Dictionary = {"pt_BR": "Português"}
const DEFAULT_FPS_LIMIT: int = 60

## Tamanho da janela quando a tela cheia está desligada.
var resolution: Vector2i = RESOLUTIONS[0]
## A tela cheia usa a resolução nativa do monitor, com tudo desenhado nítido nela; é o
## padrão, para o jogo abrir na melhor resolução da máquina.
var fullscreen: bool = true
var fps_limit: int = DEFAULT_FPS_LIMIT
var locale: String = LOCALES[0]


## Passa para a resolução seguinte (`step` 1) ou anterior (-1) da lista, dando a volta.
func step_resolution(step: int) -> void:
	var index := RESOLUTIONS.find(resolution)
	resolution = RESOLUTIONS[posmod(maxi(index, 0) + step, RESOLUTIONS.size())]


## O tamanho de janela que cabe em `available` (a área livre da tela): `wanted`, se
## couber; senão, o maior da lista que cabe; e, se nenhum couber, a própria área. Uma
## janela maior que a tela ficaria com parte do jogo de fora. O(r) nas resoluções.
static func fit_resolution(wanted: Vector2i, available: Vector2i) -> Vector2i:
	if available.x <= 0 or available.y <= 0:
		return wanted
	if wanted.x <= available.x and wanted.y <= available.y:
		return wanted
	var best := Vector2i.ZERO
	for option: Vector2i in RESOLUTIONS:
		if option.x <= available.x and option.y <= available.y and option.x > best.x:
			best = option
	if best == Vector2i.ZERO:
		return available
	return best


func step_fps_limit(step: int) -> void:
	var index := FPS_LIMITS.find(fps_limit)
	fps_limit = FPS_LIMITS[posmod(maxi(index, 0) + step, FPS_LIMITS.size())]


func step_locale(step: int) -> void:
	var index := LOCALES.find(locale)
	locale = LOCALES[posmod(maxi(index, 0) + step, LOCALES.size())]


func toggle_fullscreen() -> void:
	fullscreen = not fullscreen


func resolution_label() -> String:
	return "%d x %d" % [resolution.x, resolution.y]


## O valor da linha Resolução das Opções. Em tela cheia o jogo usa a resolução nativa, e a
## escolhida só vale para a janela: o texto diz isso, para não parecer que a tela cheia
## está em 1280 x 720. Na janela, se a escolhida não cabe em `available` (a área livre da
## tela; zero quando não se sabe), mostra também o tamanho que a janela usa de verdade.
func resolution_option_label(available: Vector2i = Vector2i.ZERO) -> String:
	if fullscreen:
		return "%s (na janela)" % resolution_label()
	var size := fit_resolution(resolution, available)
	if size != resolution:
		return "%s (cabe %d x %d)" % [resolution_label(), size.x, size.y]
	return resolution_label()


func fullscreen_label() -> String:
	return "Ligada" if fullscreen else "Desligada"


func fps_limit_label() -> String:
	return "Sem limite" if fps_limit == 0 else "%d" % fps_limit


func locale_label() -> String:
	return LOCALE_NAMES.get(locale, locale)


func to_dict() -> Dictionary:
	return {
		"version": VERSION,
		"resolution": [resolution.x, resolution.y],
		"fullscreen": fullscreen,
		"fps_limit": fps_limit,
		"locale": locale,
	}


## Monta as opções a partir de um dicionário lido de arquivo. Cada entrada ausente ou
## inválida fica com o valor padrão e é descrita em `problems`. O(1).
static func from_dict(
	data: Dictionary, problems: PackedStringArray = PackedStringArray()
) -> GameSettings:
	var settings := GameSettings.new()
	var size: Variant = data.get("resolution")
	var wanted := _as_resolution(size)
	if RESOLUTIONS.has(wanted):
		settings.resolution = wanted
	else:
		problems.append("resolução ausente ou fora da lista")
	var wants_fullscreen: Variant = data.get("fullscreen")
	if wants_fullscreen is bool:
		settings.fullscreen = wants_fullscreen
	else:
		problems.append("tela cheia precisa ser verdadeiro ou falso")
	var limit: Variant = data.get("fps_limit")
	if JsonValues.is_whole(limit) and FPS_LIMITS.has(int(limit)):
		settings.fps_limit = int(limit)
	else:
		problems.append("limite de FPS ausente ou fora da lista")
	var language: Variant = data.get("locale")
	if language is String and LOCALES.has(language):
		settings.locale = language
	else:
		problems.append("idioma ausente ou fora da lista")
	return settings


# Uma resolução vem como lista de dois números inteiros; qualquer outra coisa vira (0, 0).
static func _as_resolution(value: Variant) -> Vector2i:
	if not value is Array:
		return Vector2i.ZERO
	var pair := value as Array
	if pair.size() != 2 or not JsonValues.is_whole(pair[0]) or not JsonValues.is_whole(pair[1]):
		return Vector2i.ZERO
	return Vector2i(int(pair[0]), int(pair[1]))
