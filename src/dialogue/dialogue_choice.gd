class_name DialogueChoice
extends RefCounted
## Uma opção de escolha de um diálogo (RF14.3 e RF14.4). Classe de dados.

## Nome da escolha, registrado na história quando ela é feita.
var id: StringName = &""
var text: String = ""
## Trecho para onde a escolha leva. Vazio: o diálogo termina.
var next: String = ""
## Condição para a opção aparecer; `null` quando vale sempre (CP05).
var condition: DialogueCondition
## O que a escolha muda na história; `null` quando não muda nada.
var effect: DialogueEffect
