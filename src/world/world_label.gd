@tool
class_name WorldLabel
extends Label
## Um texto curto no cenário, como o nome de um lugar ou de um objeto. Letras claras com
## contorno, para ler sobre qualquer chão.

const FONT_SIZE: int = 12
const OUTLINE_SIZE: int = 4


func _init() -> void:
	add_theme_font_size_override("font_size", FONT_SIZE)
	add_theme_color_override("font_color", Palette.TEXT)
	add_theme_color_override("font_outline_color", Palette.TEXT_OUTLINE)
	add_theme_constant_override("outline_size", OUTLINE_SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
