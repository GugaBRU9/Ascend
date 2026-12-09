class_name ItemData
extends Resource
## Dados de um item de mochila (SB06). Cada item é um arquivo `.tres` em `data/items`.
##
## O nome é curto e a descrição só aparece depois que o jogador escolhe o item (UX04 e
## UX05). O que o item trata fica na tabela dos ferimentos (`Injury.treatments`), pelo
## `id` dele.

## A forma do ícone segue a categoria, para ela ser reconhecida sem depender só da cor.
## Fragmentos do engaste (CR01) são montados pelo jogo, sem arquivo.
enum Category { MEDICINE, WATER, FOOD, OTHER, FRAGMENT }

## Itens iguais empilham até este número por espaço (SB06).
const DEFAULT_STACK: int = 5
const MAX_NAME_LENGTH: int = 28
const MAX_GLYPH_LENGTH: int = 2

## Nome usado nos dados: minúsculo, sem acento e sem espaço.
@export var id: StringName = &""
@export var display_name: String = "Item"
@export_multiline var description: String = ""
@export var category: Category = Category.OTHER
@export var tint: Color = Palette.ITEM
## Uma ou duas letras desenhadas no ícone, para itens da mesma categoria não dependerem
## só da cor (RV05).
@export var glyph: String = ""
@export var max_stack: int = DEFAULT_STACK
## Marcas que agrupam itens parecidos nas combinações do crafting (CR11): "pao" vale
## para pão, torrada e pão na chapa.
@export var tags: PackedStringArray = PackedStringArray()
## Ferramenta: o crafting a exige, mas não a gasta (a frigideira no fogão).
@export var is_tool: bool = false
## Um prato pronto: a Mochila oferece a ação de comer.
@export var edible: bool = false
## Tipo de evolução do fragmento que sai ao desmontar o item ("fogo"); vazio: não se
## desmonta (CR01, item 2).
@export var dismantles_into: String = ""

@export_group("Cura (SB04)")
## Vida recuperada ao usar. Zero: o item não cura.
@export var heal_amount: float = 0.0

@export_group("Água e comida (SB08 e SB09)")
## Porções de água de uma unidade cheia.
@export var water_portions: int = 0
## Recipiente: continua na mochila depois de vazio e pode ser enchido de novo.
@export var refillable: bool = false
## Porções de comida de uma unidade.
@export var food_portions: int = 0
## Vida que comer uma unidade devolve ao protagonista. Pouca: a comida não substitui o
## remédio no meio de uma luta; um prato feito devolve mais que a comida crua.
@export var meal_heal: float = 0.0


## Verdadeiro para o item que guarda quanta água ainda tem: ocupa um espaço só para ele.
func tracks_water() -> bool:
	return water_portions > 0 and max_stack == 1


## Devolve a lista de problemas encontrados nos valores; vazia quando está tudo certo.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if String(id).is_empty():
		problems.append("id não pode ser vazio")
	if display_name.strip_edges().is_empty() or display_name.length() > MAX_NAME_LENGTH:
		problems.append("display_name deve ter de 1 a %d caracteres" % MAX_NAME_LENGTH)
	if glyph.length() > MAX_GLYPH_LENGTH:
		problems.append("glyph deve ter no máximo %d letras" % MAX_GLYPH_LENGTH)
	if max_stack < 1 or max_stack > DEFAULT_STACK:
		problems.append("max_stack deve ficar entre 1 e %d" % DEFAULT_STACK)
	if heal_amount < 0.0 or water_portions < 0 or food_portions < 0 or meal_heal < 0.0:
		problems.append(
			"heal_amount, water_portions, food_portions e meal_heal não podem ser negativos"
		)
	if water_portions > 1 and max_stack != 1:
		problems.append("um item com mais de uma porção de água não empilha (max_stack 1)")
	for tag: String in tags:
		if tag.is_empty() or tag.begins_with("#") or tag.contains(" "):
			problems.append("marca inválida: '%s'" % tag)
	if not dismantles_into.is_empty() and EvolutionType.from_id(dismantles_into) < 0:
		problems.append("dismantles_into não é um tipo de evolução: '%s'" % dismantles_into)
	if refillable and not tracks_water():
		problems.append("um recipiente precisa de water_portions e de max_stack 1")
	return problems
