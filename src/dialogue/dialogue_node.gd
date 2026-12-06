class_name DialogueNode
extends RefCounted
## Um trecho de um diálogo: uma sequência de falas e, no fim, as opções de escolha ou o
## trecho seguinte. Classe de dados.

var id: String = ""
var lines: Array[DialogueLine] = []
var choices: Array[DialogueChoice] = []
## Trecho seguinte quando não há escolhas. Vazio: o diálogo termina.
var next: String = ""
## O que muda na história ao entrar neste trecho; `null` quando não muda nada.
var effect: DialogueEffect
