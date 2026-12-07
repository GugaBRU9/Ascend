class_name HudAbilities
extends Control
## As 2 habilidades equipadas no HUD (CB07 e UI01), ao lado das cargas da esquiva: um
## quadro por espaço, com a letra do tipo, o botão embaixo e a recarga escurecendo o
## quadro de cima para baixo. O HUD só mostra isto em combate.

const BOX_SIZE: float = 30.0
const GAP: float = 8.0
const FONT_SIZE: int = 16
const KEY_FONT_SIZE: int = 11
const KEY_HEIGHT: float = 14.0

var _player: Player
var _letters: PackedStringArray = PackedStringArray(["", ""])
var _colors: Array[Color] = [Palette.HUD_BACK, Palette.HUD_BACK]
var _keys: PackedStringArray = PackedStringArray(["", ""])
var _ratios: PackedFloat32Array = PackedFloat32Array([0.0, 0.0])


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(
		EvolutionState.SLOT_COUNT * (BOX_SIZE + GAP), BOX_SIZE + KEY_HEIGHT
	)


func bind(player: Player) -> void:
	_player = player


## Verdadeiro se há ao menos uma habilidade equipada.
func has_any() -> bool:
	return not (_letters[0].is_empty() and _letters[1].is_empty())


## As letras dos espaços, para os testes ("V", "" ...).
func letters() -> PackedStringArray:
	return _letters


## Lê o protagonista e redesenha só se algo mudou. O(1).
func refresh(gamepad: bool) -> void:
	if _player == null:
		return
	var changed := false
	for slot: int in EvolutionState.SLOT_COUNT:
		var ability := AbilityCatalog.find(_player.evolution.equipped(slot))
		var letter := EvolutionType.glyph(ability.type()) if ability != null else ""
		var color := EvolutionType.color(ability.type()) if ability != null else Palette.HUD_BACK
		var action := InputScheme.ABILITY_1 if slot == 0 else InputScheme.ABILITY_2
		var key := InputPrompts.label(action, gamepad)
		var ratio := snappedf(_player.abilities.cooldown_ratio(slot), 0.02)
		if letter != _letters[slot] or key != _keys[slot] or ratio != _ratios[slot]:
			_letters[slot] = letter
			_colors[slot] = color
			_keys[slot] = key
			_ratios[slot] = ratio
			changed = true
	if changed:
		queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	for slot: int in EvolutionState.SLOT_COUNT:
		var origin := Vector2(slot * (BOX_SIZE + GAP), 0.0)
		var box := Rect2(origin, Vector2(BOX_SIZE, BOX_SIZE))
		var empty := _letters[slot].is_empty()
		draw_rect(box, Palette.HUD_BACK if empty else _colors[slot])
		if _ratios[slot] > 0.0:
			draw_rect(Rect2(origin, Vector2(BOX_SIZE, BOX_SIZE * _ratios[slot])), Palette.HUD_BACK)
		draw_rect(box, Palette.TEXT, false, 1.0)
		var baseline := origin + Vector2(0.0, BOX_SIZE * 0.5 + FONT_SIZE * 0.35)
		var text := "–" if empty else _letters[slot]
		draw_string(
			font, baseline, text, HORIZONTAL_ALIGNMENT_CENTER, BOX_SIZE, FONT_SIZE, Palette.TEXT
		)
		draw_string(
			font,
			origin + Vector2(-GAP * 0.5, BOX_SIZE + KEY_HEIGHT - 2.0),
			_keys[slot],
			HORIZONTAL_ALIGNMENT_CENTER,
			BOX_SIZE + GAP,
			KEY_FONT_SIZE,
			Palette.HUD_DIM
		)
