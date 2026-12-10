class_name CraftOutcome
extends RefCounted
## O resultado de uma tentativa de crafting (CR09): toda combinação dá um retorno, um
## item novo ou uma fala do protagonista explicando por que não funciona.

enum Kind { EMPTY, NEEDS_TOOL, FAILED, MADE }

var kind: Kind = Kind.FAILED
## A regra que decidiu, ou `null` (seleção vazia, falta de ferramenta, nenhuma regra).
var rule: CraftRule
## A fala do protagonista ou o comentário da receita.
var line: String = ""
## O item feito, quando `kind` é `MADE`.
var result: ItemData
## Os itens que a tentativa gasta: os ingredientes, nunca as ferramentas.
var consumes: Array[ItemData] = []
## A falha gastaria os ingredientes fora das áreas de tutorial (CR10).
var can_waste: bool = false
## Preenchidos por quem aplica a tentativa (`CraftRunner`).
var wasted: bool = false
var discovered: bool = false
## A combinação como ela aparece no catálogo: "Fogão: Ovo + Leite → Ovos mexidos".
var catalog_text: String = ""


func is_made() -> bool:
	return kind == Kind.MADE
