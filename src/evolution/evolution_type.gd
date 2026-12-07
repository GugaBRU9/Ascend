class_name EvolutionType
extends RefCounted
## Os 9 tipos de evolução (RF12): Velocidade, Força, Vigor, Mente, Fogo, Energia, Água,
## Terra e Ar. Os fragmentos do engaste carregam um deles (CR01), e a evolução do
## personagem investe pontos neles (etapa 8).
##
## Cada tipo tem um nome, um `id` para os arquivos de dados, duas letras para o ícone e
## uma cor. A cor nunca é a única pista: as letras distinguem os tipos (RV05).

enum Kind { SPEED, STRENGTH, VIGOR, MIND, FIRE, ENERGY, WATER, EARTH, AIR }

const NONE: int = -1
const KINDS: Array[Kind] = [
	Kind.SPEED,
	Kind.STRENGTH,
	Kind.VIGOR,
	Kind.MIND,
	Kind.FIRE,
	Kind.ENERGY,
	Kind.WATER,
	Kind.EARTH,
	Kind.AIR,
]
const NAMES: Array[String] = [
	"Velocidade", "Força", "Vigor", "Mente", "Fogo", "Energia", "Água", "Terra", "Ar"
]
const IDS: Array[String] = [
	"velocidade", "forca", "vigor", "mente", "fogo", "energia", "agua", "terra", "ar"
]
const GLYPHS: Array[String] = ["Ve", "Fç", "Vi", "Me", "Fo", "En", "Ág", "Te", "Ar"]
const COLORS: Array[Color] = [
	Color("f0e442"),
	Color("d55e00"),
	Color("cc79a7"),
	Color("b19cd9"),
	Color("ff7f2a"),
	Color("56b4e9"),
	Color("0072b2"),
	Color("a0785a"),
	Color("c8e6f0"),
]


static func display_name(kind: int) -> String:
	return NAMES[kind] if is_valid(kind) else "?"


static func id_of(kind: int) -> String:
	return IDS[kind] if is_valid(kind) else ""


static func glyph(kind: int) -> String:
	return GLYPHS[kind] if is_valid(kind) else "?"


static func color(kind: int) -> Color:
	return COLORS[kind] if is_valid(kind) else Palette.ITEM


## O tipo de um `id` como "fogo", ou `NONE` se não existe. O(9).
static func from_id(type_id: String) -> int:
	return IDS.find(type_id)


static func is_valid(kind: int) -> bool:
	return kind >= 0 and kind < KINDS.size()
