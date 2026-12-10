class_name OptionsScreen
extends VBoxContainer
## As Opções (UI03), usadas dentro da Pausa e do Menu principal: só três itens, Vídeo,
## Controles e Idioma. O detalhe de cada um só aparece depois de escolhido (UX05).
##
## Cada mudança vale na hora e é gravada (`Settings.commit`). Voltar sobe um nível: do
## detalhe para a lista, e da lista para o menu de onde as Opções foram abertas (UX06).

## Emitido quando a tela mostrada muda, para quem abriu as Opções atualizar o rodapé.
signal section_changed

enum Section { LIST, VIDEO, CONTROLS, LANGUAGE }

const VIDEO := &"video"
const CONTROLS := &"controles"
const LANGUAGE := &"idioma"
const RESOLUTION := &"resolucao"
const FULLSCREEN := &"tela_cheia"
const FPS_LIMIT := &"limite_fps"
const SECTION_TITLES: Dictionary = {
	Section.LIST: "Opções",
	Section.VIDEO: "Opções · Vídeo",
	Section.CONTROLS: "Opções · Controles",
	Section.LANGUAGE: "Opções · Idioma",
}
const CONTROLS_FONT_SIZE: int = 14

var section: Section = Section.LIST

var _title: Label
var _sections: MenuList = MenuList.new()
var _sections_view: MenuListView
var _video: MenuList = MenuList.new()
var _video_view: MenuListView
var _language: MenuList = MenuList.new()
var _language_view: MenuListView
var _controls: GridContainer


func _init() -> void:
	add_theme_constant_override("separation", 12)
	_title = MenuStyle.title(SECTION_TITLES[Section.LIST])
	add_child(_title)
	_sections.add(VIDEO, "Vídeo", MenuIcons.VIDEO)
	_sections.add(CONTROLS, "Controles", MenuIcons.CONTROLS)
	_sections.add(LANGUAGE, "Idioma", MenuIcons.LANGUAGE)
	_sections_view = _add_view(_sections)
	_sections_view.activated.connect(_enter)
	_video.add(RESOLUTION, "Resolução")
	_video.add(FULLSCREEN, "Tela cheia")
	_video.add(FPS_LIMIT, "Limite de FPS")
	_video_view = _add_view(_video)
	_video_view.activated.connect(_change_video.bind(1))
	for locale: String in GameSettings.LOCALES:
		_language.add(StringName(locale), GameSettings.LOCALE_NAMES.get(locale, locale))
	_language_view = _add_view(_language)
	_language_view.activated.connect(_choose_language)
	_controls = GridContainer.new()
	_controls.columns = 3
	_controls.add_theme_constant_override("h_separation", 28)
	_controls.add_theme_constant_override("v_separation", 3)
	add_child(_controls)
	_build_controls()
	visible = false


## Abre as Opções na lista dos três itens.
func open() -> void:
	visible = true
	_sections.select_first()
	_show(Section.LIST)


## Lê os botões. Devolve falso quando o jogador voltou da lista: quem abriu as Opções deve
## fechá-las.
func read_input() -> bool:
	if MenuInput.back():
		if section == Section.LIST:
			visible = false
			section_changed.emit()
			return false
		_show(Section.LIST)
		return true
	match section:
		Section.LIST:
			_read_list(_sections)
			if MenuInput.accept():
				_enter(_sections.selected_id())
		Section.VIDEO:
			_read_list(_video)
			if MenuInput.left():
				_change_video(_video.selected_id(), -1)
			elif MenuInput.right() or MenuInput.accept():
				_change_video(_video.selected_id(), 1)
		Section.LANGUAGE:
			_read_list(_language)
			if MenuInput.accept():
				_choose_language(_language.selected_id())
	return true


## Rodapé com os botões que valem na tela atual (UI08).
func hint(gamepad: bool) -> String:
	if section == Section.VIDEO:
		var left := InputPrompts.label(InputScheme.MOVE_LEFT, gamepad)
		var right := InputPrompts.label(InputScheme.MOVE_RIGHT, gamepad)
		var change := left if left == right else "%s / %s" % [left, right]
		return MenuInput.hint(gamepad, "[%s] mudar" % change)
	if section == Section.CONTROLS:
		return "[%s] voltar" % ("B" if gamepad else "Esc")
	return MenuInput.hint(gamepad)


## Identificador da opção marcada na tela atual, ou vazio na tabela de controles.
func selected_id() -> StringName:
	match section:
		Section.LIST:
			return _sections.selected_id()
		Section.VIDEO:
			return _video.selected_id()
		Section.LANGUAGE:
			return _language.selected_id()
	return &""


## Valor mostrado ao lado de uma opção de vídeo.
func video_value(id: StringName) -> String:
	return _video.value_of(id)


## Quantas linhas a tabela de controles tem, sem o cabeçalho.
func controls_row_count() -> int:
	@warning_ignore("integer_division")
	return _controls.get_child_count() / _controls.columns - 1


func _read_list(list: MenuList) -> void:
	if MenuInput.up():
		list.move(-1)
	elif MenuInput.down():
		list.move(1)


func _enter(id: StringName) -> void:
	match id:
		VIDEO:
			_video.select_first()
			_show(Section.VIDEO)
		CONTROLS:
			_show(Section.CONTROLS)
		LANGUAGE:
			_language.select_id(StringName(Settings.current.locale))
			_show(Section.LANGUAGE)


func _show(new_section: Section) -> void:
	section = new_section
	_title.text = SECTION_TITLES[section]
	_sections_view.visible = section == Section.LIST
	_video_view.visible = section == Section.VIDEO
	_controls.visible = section == Section.CONTROLS
	_language_view.visible = section == Section.LANGUAGE
	_refresh_values()
	section_changed.emit()


func _refresh_values() -> void:
	var settings := Settings.current
	_video.set_value(RESOLUTION, settings.resolution_option_label(Settings.usable_screen_size()))
	_video.set_value(FULLSCREEN, settings.fullscreen_label())
	_video.set_value(FPS_LIMIT, settings.fps_limit_label())
	for locale: String in GameSettings.LOCALES:
		_language.set_value(StringName(locale), "em uso" if locale == settings.locale else "")


func _change_video(id: StringName, step: int) -> void:
	var settings := Settings.current
	match id:
		RESOLUTION:
			settings.step_resolution(step)
		FULLSCREEN:
			settings.toggle_fullscreen()
		FPS_LIMIT:
			settings.step_fps_limit(step)
		_:
			return
	Settings.commit()
	_refresh_values()


func _choose_language(id: StringName) -> void:
	var locale := String(id)
	if not GameSettings.LOCALES.has(locale) or locale == Settings.current.locale:
		return
	Settings.current.locale = locale
	Settings.commit()
	_refresh_values()


func _add_view(list: MenuList) -> MenuListView:
	var view := MenuListView.new()
	view.bind(list)
	view.visible = false
	add_child(view)
	return view


# A tabela do esquema de controles (UI09): ação, teclado e mouse, controle.
func _build_controls() -> void:
	for header: String in ["Ação", "Teclado e mouse", "Controle"]:
		_controls.add_child(MenuStyle.label(header, CONTROLS_FONT_SIZE, Palette.MENU_ACCENT))
	for row: ControlsReference.Row in ControlsReference.rows():
		_controls.add_child(MenuStyle.label(row.name, CONTROLS_FONT_SIZE))
		_controls.add_child(MenuStyle.label(row.keyboard, CONTROLS_FONT_SIZE))
		_controls.add_child(MenuStyle.label(row.gamepad, CONTROLS_FONT_SIZE))
