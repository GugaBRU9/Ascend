class_name DialogueLine
extends RefCounted
## Uma fala de um diálogo: quem fala e o texto. Classe de dados.

## Nome de quem fala, como aparece na caixa (RF14.3). Vazio: narração.
var speaker: String = ""
var text: String = ""
## Condição para a fala aparecer; `null` quando vale sempre.
var condition: DialogueCondition


## Uma fala que vale sempre: `who` é o rótulo de quem fala (vazio: narração).
static func of(who: String, what: String) -> DialogueLine:
	var line := DialogueLine.new()
	line.speaker = who
	line.text = what
	return line
