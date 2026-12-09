class_name GameHud
extends CanvasLayer
## HUD do jogo (UI01): contextual. Cada elemento só aparece quando é útil e some sozinho;
## fora de combate, com a vida cheia e nada por perto, a tela fica limpa.
##
## Só escuta o protagonista, o grupo, o campo de infectados e a história; nenhuma regra do
## jogo depende deste nó (RV02). As regras de quando cada coisa aparece ficam em classes
## sem cena (`LingerVisibility`, `CombatTracker`, `NoticeQueue`, `ThreatCompass`).

## Os infectados são consultados 10 vezes por segundo, não a cada quadro (CD09).
const POLL_INTERVAL: float = 0.1
const MARGIN: int = 24
const LOW_HEALTH: float = 0.5
const HEALTH_LINGER: float = 3.0
const WEAPON_FONT_SIZE: int = 15
const INJURY_FONT_SIZE: int = 13
## Tempo que os atalhos ficam na tela depois de um item ser usado ou trocado.
const QUICK_LINGER: float = 3.0
## Quanto as cargas da esquiva, as habilidades e a arma ficam depois do combate, em
## segundos: um infectado que perde e reacha a pista não faz os painéis piscarem.
const COMBAT_LINGER: float = 2.0

@export var player: Player
@export var enemy_field: EnemyField
@export var party: Party

var combat: CombatTracker = CombatTracker.new()

var _health: HudHealthBar
var _dodge: HudPips
var _abilities: HudAbilities
var _companions: HudCompanions
var _threats: HudThreats
var _objective: HudObjective
var _notices: HudNotices
var _hint: HudHint
var _weapon_panel: PanelContainer
var _weapon_label: Label
var _injuries: Label
var _quick: HudQuickItems
var _boss: HudBossBar
var _health_rule: LingerVisibility = LingerVisibility.new(HEALTH_LINGER)
var _quick_rule: LingerVisibility = LingerVisibility.new(QUICK_LINGER)
var _combat_rule: LingerVisibility = LingerVisibility.new(COMBAT_LINGER)
var _poll_left: float = 0.0


func _init() -> void:
	layer = 80
	_build()


func _ready() -> void:
	Story.objective_changed.connect(_objective.set_objective)
	Notices.posted.connect(_notices.post)
	if player == null or player.survivor == null:
		GameLog.error("hud", "GameHud sem protagonista pronto: o HUD não aparece.")
		set_process(false)
		return
	_objective.player = player
	_objective.set_objective(Story.objective)
	_companions.watch(party)
	player.hurt.connect(_on_player_hurt)
	player.attack_struck.connect(_on_attack_struck)
	player.ability_used.connect(_on_ability_used)
	_weapon_label.text = player.weapon.display_name if player.weapon != null else ""
	_quick.player = player
	_abilities.bind(player)
	player.quick_slots.changed.connect(_show_quick_items)
	player.quick_item_pressed.connect(_on_quick_item_pressed)
	player.survivor.injuries.changed.connect(_on_injuries_changed)
	_on_injuries_changed()


## Deixa o objetivo fixo na tela (prólogo) ou com o tempo normal de 4 s.
func pin_objective(pinned: bool) -> void:
	_objective.pinned = pinned


## A dica fixa (com o botão), embaixo e no meio: quem a põe e a tira é o lugar.
func hint() -> HudHint:
	return _hint


## Mostra o objetivo e a seta até ele por 3 s (UI02). Chamado enquanto o botão de
## Personagem é segurado.
func peek_objective() -> void:
	_objective.peek()


## Mostra a barra de vida do chefe `boss` no alto da tela até ele morrer (RF07.4).
func show_boss(boss: Infected, title: String) -> void:
	_boss.track(boss, title)


## O nome do chefe na barra, ou vazio sem barra na tela.
func boss_text() -> String:
	return _boss.text()


func is_health_shown() -> bool:
	return _health.visible


func is_dodge_shown() -> bool:
	return _dodge.visible


## As habilidades equipadas aparecem só em combate (CB07).
func is_abilities_shown() -> bool:
	return _abilities.visible


func ability_letters() -> PackedStringArray:
	return _abilities.letters()


func is_weapon_shown() -> bool:
	return _weapon_panel.visible


func weapon_text() -> String:
	return _weapon_label.text


## Nomes dos companheiros com ícone na tela.
func companions_shown() -> PackedStringArray:
	return _companions.shown_names()


## Quantas setas de ameaça estão na tela.
func threat_count() -> int:
	return _threats.count()


## Texto do objetivo na tela, ou vazio.
func objective_text() -> String:
	return _objective.shown_text()


func is_objective_arrow_shown() -> bool:
	return _objective.is_arrow_shown()


func notice_texts() -> PackedStringArray:
	return _notices.shown_texts()


func is_quick_shown() -> bool:
	return _quick.visible


## O que cada atalho de item rápido mostra, como "1 Curativo x2".
func quick_labels() -> PackedStringArray:
	return _quick.labels()


## Os ferimentos do protagonista escritos ao lado da vida, ou vazio se não aparecem.
func injuries_text() -> String:
	return _injuries.text if _injuries.visible else ""


## O(1) por quadro; a cada 0,1 s consulta os infectados, O(n).
func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	_poll_left -= delta
	if _poll_left <= 0.0:
		_poll_left = POLL_INTERVAL
		_poll_enemies()
	var fighting := combat.tick(delta) and not player.is_dead()
	var ratio := player.health.ratio()
	_health.set_ratio(ratio)
	_health.visible = _health_rule.tick(delta, fighting or ratio < LOW_HEALTH)
	var combat_shown := _combat_rule.tick(delta, fighting) and not player.is_dead()
	_dodge.set_counts(player.dodge_charges(), player.tuning.dodge_charges)
	_dodge.visible = combat_shown
	if combat_shown:
		_abilities.refresh(InputDevice.is_gamepad())
	_abilities.visible = combat_shown and _abilities.has_any()
	_weapon_panel.visible = combat_shown and player.armed and not _weapon_label.text.is_empty()
	_injuries.visible = _health.visible and not _injuries.text.is_empty()
	_quick.visible = _quick_rule.tick(delta, fighting) and not player.quick_slots.is_empty()
	if _quick.visible:
		_quick.refresh()
	_companions.refresh(delta)
	_objective.tick(delta)
	_notices.tick(delta)


func _poll_enemies() -> void:
	if not is_instance_valid(enemy_field):
		combat.set_hunters(0)
		_threats.set_hunters(PackedVector2Array())
		return
	var hunters := enemy_field.hunting_positions()
	combat.set_hunters(hunters.size())
	_threats.set_hunters(hunters)


func _build() -> void:
	_threats = HudThreats.new()
	_threats.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_threats)
	_objective = HudObjective.new()
	_objective.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_objective)
	# Canto inferior esquerdo: os companheiros em cima, a vida e a esquiva embaixo.
	var corner := VBoxContainer.new()
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	corner.alignment = BoxContainer.ALIGNMENT_END
	corner.add_theme_constant_override("separation", 10)
	corner.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	corner.grow_vertical = Control.GROW_DIRECTION_BEGIN
	corner.offset_left = MARGIN
	corner.offset_bottom = -MARGIN
	corner.offset_top = -MARGIN
	add_child(corner)
	_companions = HudCompanions.new()
	corner.add_child(_companions)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 14)
	corner.add_child(row)
	_health = HudHealthBar.new()
	_health.visible = false
	row.add_child(_health)
	_dodge = HudPips.new()
	_dodge.visible = false
	row.add_child(_dodge)
	_abilities = HudAbilities.new()
	_abilities.visible = false
	row.add_child(_abilities)
	_injuries = Label.new()
	_injuries.add_theme_font_size_override("font_size", INJURY_FONT_SIZE)
	_injuries.add_theme_color_override("font_color", Palette.TEXT)
	_injuries.add_theme_color_override("font_outline_color", Palette.TEXT_OUTLINE)
	_injuries.add_theme_constant_override("outline_size", 4)
	_injuries.visible = false
	row.add_child(_injuries)
	_build_right_corner()
	_boss = HudBossBar.new()
	_boss.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss.offset_left = -HudBossBar.BAR_SIZE.x / 2.0
	_boss.offset_right = HudBossBar.BAR_SIZE.x / 2.0
	_boss.offset_top = HudBossBar.TOP
	add_child(_boss)
	# A dica fixa, embaixo e no meio, longe da vida e dos atalhos.
	_hint = HudHint.new()
	_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.offset_bottom = -HudHint.BOTTOM
	_hint.offset_top = -HudHint.BOTTOM
	add_child(_hint)
	_notices = HudNotices.new()
	_notices.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_notices.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_notices.offset_right = -MARGIN
	_notices.offset_left = -MARGIN
	_notices.offset_top = MARGIN
	_notices.offset_bottom = MARGIN
	add_child(_notices)


# Canto inferior direito: os atalhos de item rápido em cima e a arma em uso embaixo.
func _build_right_corner() -> void:
	var corner := VBoxContainer.new()
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	corner.alignment = BoxContainer.ALIGNMENT_END
	corner.add_theme_constant_override("separation", 10)
	corner.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	corner.grow_vertical = Control.GROW_DIRECTION_BEGIN
	corner.offset_right = -MARGIN
	corner.offset_left = -MARGIN
	corner.offset_bottom = -MARGIN
	corner.offset_top = -MARGIN
	add_child(corner)
	_quick = HudQuickItems.new()
	_quick.size_flags_horizontal = Control.SIZE_SHRINK_END
	corner.add_child(_quick)
	var background := StyleBoxFlat.new()
	background.bg_color = Palette.HUD_BACK
	background.set_content_margin_all(8.0)
	background.set_corner_radius_all(4)
	_weapon_panel = PanelContainer.new()
	_weapon_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_weapon_panel.add_theme_stylebox_override("panel", background)
	_weapon_panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	_weapon_panel.visible = false
	_weapon_label = Label.new()
	_weapon_label.add_theme_font_size_override("font_size", WEAPON_FONT_SIZE)
	_weapon_label.add_theme_color_override("font_color", Palette.TEXT)
	_weapon_panel.add_child(_weapon_label)
	corner.add_child(_weapon_panel)


func _on_player_hurt(_damage: float) -> void:
	combat.note_hit()
	_health_rule.show_for(HEALTH_LINGER)


func _on_attack_struck(_hit: HitInfo, hits: int, _charged: bool) -> void:
	if hits > 0:
		combat.note_hit()


func _on_ability_used(_ability: AbilityData, _direction: Vector2, hits: int) -> void:
	if hits > 0:
		combat.note_hit()


# Os atalhos aparecem em combate e, por um tempo, ao trocar ou usar um item (UI01).
func _show_quick_items() -> void:
	_quick_rule.show_for(QUICK_LINGER)


func _on_quick_item_pressed(_slot: int, _used: bool) -> void:
	_show_quick_items()


func _on_injuries_changed() -> void:
	_injuries.text = player.survivor.injuries.summary()
