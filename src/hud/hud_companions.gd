class_name HudCompanions
extends Control
## Ícones dos companheiros no HUD (UI01), acima da vida: só aparecem para quem acabou de
## levar um golpe, está com menos da metade da vida, tem um ferimento sem tratar (CP06) ou
## caiu.
##
## Cada ícone tem a inicial do nome e uma barrinha de vida. Quem caiu ganha um X por cima
## e a palavra "caiu"; quem está ferido, a palavra "ferido": o estado não depende só da
## cor (RV05).

const BADGE_SIZE: float = 30.0
const BAR_HEIGHT: float = 4.0
const GAP: float = 10.0
const FONT_SIZE: int = 16
const SMALL_FONT_SIZE: int = 11
const LOW_RATIO: float = 0.5
const LINGER: float = 3.0
const DOWNED_TEXT: String = "caiu"
const INJURED_TEXT: String = "ferido"

var party: Party

# Regra de visibilidade de cada companheiro, pela instância dele.
var _rules: Dictionary = {}
var _shown: Array[Companion] = []
# Resumo numérico do que está desenhado, para só redesenhar quando algo muda.
var _signature: int = 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## Liga os ícones ao grupo. Sem grupo, nada aparece.
func watch(new_party: Party) -> void:
	party = new_party
	if party == null:
		return
	party.companion_added.connect(_track)
	party.companion_removed.connect(_untrack)
	for companion: Companion in party.members():
		_track(companion)


## Nomes dos companheiros com ícone na tela agora.
func shown_names() -> PackedStringArray:
	var names := PackedStringArray()
	for companion: Companion in _shown:
		names.append(companion.data.display_name)
	return names


## Decide quem aparece e redesenha só quando algo muda. O(n), com n no máximo 3.
func refresh(delta: float) -> void:
	_shown.clear()
	var signature := 0
	if is_instance_valid(party):
		for companion: Companion in party.members():
			var rule := _rules.get(companion.get_instance_id()) as LingerVisibility
			if rule == null:
				continue
			var ratio := companion.brain.health.ratio()
			var downed := companion.is_downed()
			var injured := not companion.survivor.injuries.is_empty()
			if not rule.tick(delta, downed or injured or ratio < LOW_RATIO):
				continue
			_shown.append(companion)
			var state := roundi(ratio * 100.0) * 4 + int(downed) * 2 + int(injured) + 1
			signature = (signature * 131 + state) * 131 + (companion.get_instance_id() & 0xFFFF)
	visible = not _shown.is_empty()
	if signature == _signature:
		return
	_signature = signature
	custom_minimum_size = Vector2(
		_shown.size() * (BADGE_SIZE + GAP), BADGE_SIZE + BAR_HEIGHT + 4.0 + SMALL_FONT_SIZE
	)
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	for index: int in _shown.size():
		var companion := _shown[index]
		var origin := Vector2(index * (BADGE_SIZE + GAP), 0.0)
		var badge := Rect2(origin, Vector2(BADGE_SIZE, BADGE_SIZE))
		var downed := companion.is_downed()
		draw_rect(badge, Palette.ALLY_DOWNED if downed else Palette.ALLY)
		draw_rect(badge, Palette.TEXT, false, 1.0)
		var initial := companion.data.display_name.left(1).to_upper()
		draw_string(
			font,
			origin + Vector2(0.0, BADGE_SIZE * 0.5 + FONT_SIZE * 0.35),
			initial,
			HORIZONTAL_ALIGNMENT_CENTER,
			BADGE_SIZE,
			FONT_SIZE,
			Palette.TEXT
		)
		var bar := Rect2(origin + Vector2(0.0, BADGE_SIZE + 2.0), Vector2(BADGE_SIZE, BAR_HEIGHT))
		draw_rect(bar, Palette.HUD_BACK)
		if not downed:
			var ratio := companion.brain.health.ratio()
			var color := Palette.HUD_HEALTH_LOW if ratio < LOW_RATIO else Palette.HUD_HEALTH
			draw_rect(Rect2(bar.position, Vector2(BADGE_SIZE * ratio, BAR_HEIGHT)), color)
			if not companion.survivor.injuries.is_empty():
				_draw_caption(origin, INJURED_TEXT)
			continue
		draw_line(badge.position, badge.end, Palette.TEXT, 2.0)
		draw_line(
			badge.position + Vector2(BADGE_SIZE, 0.0),
			badge.position + Vector2(0.0, BADGE_SIZE),
			Palette.TEXT,
			2.0
		)
		_draw_caption(origin, DOWNED_TEXT)


# A palavra embaixo do ícone. Ela pode ser mais larga que o ícone: fica centrada nele.
func _draw_caption(origin: Vector2, text: String) -> void:
	draw_string(
		ThemeDB.fallback_font,
		origin + Vector2(-GAP * 0.5, BADGE_SIZE + BAR_HEIGHT + 2.0 + SMALL_FONT_SIZE),
		text,
		HORIZONTAL_ALIGNMENT_CENTER,
		BADGE_SIZE + GAP,
		SMALL_FONT_SIZE,
		Palette.TEXT
	)


func _track(companion: Companion) -> void:
	var id := companion.get_instance_id()
	if _rules.has(id):
		return
	var rule := LingerVisibility.new(LINGER)
	_rules[id] = rule
	companion.hurt.connect(_on_hurt.bind(rule))


func _untrack(companion: Companion) -> void:
	_rules.erase(companion.get_instance_id())


func _on_hurt(_damage: float, rule: LingerVisibility) -> void:
	rule.show_for(LINGER)
