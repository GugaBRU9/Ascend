class_name CraftStation
extends Interactable
## Uma estação de crafting comum no cenário (CR11 e UI03): fogão, balcão. Interagir pede
## a tela de crafting dela; quem abre a tela é a cena, que liga `interacted`.

## O livro de receitas, em `data/crafting` (sem extensão).
@export var book_name: String = "cozinha"
## A estação dentro do livro ("fogao", "balcao").
@export var station_id: StringName = &""
## Área de tutorial: uma combinação errada não gasta nada (CR10).
@export var tutorial: bool = true
## A ferramenta da estação já está nela (a frigideira em cima do fogão de casa): ninguém
## precisa carregá-la na mochila.
@export var has_tool: bool = false


func book() -> CraftBook:
	return CraftBook.named(book_name)
