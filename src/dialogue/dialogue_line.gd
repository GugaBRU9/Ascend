class_name DialogueLine
extends RefCounted
## Uma fala de um diálogo: quem fala e o texto. Classe de dados.

## Nome de quem fala, como aparece na caixa (RF14.3). Vazio: narração.
var speaker: String = ""
var text: String = ""
## Condição para a fala aparecer; `null` quando vale sempre.
var condition: DialogueCondition
