class_name DialogueScript
extends RefCounted
## Um diálogo inteiro: os trechos e por onde começa. Classe de dados montada pelo
## `DialogueLoader` a partir de um arquivo de `data/dialogues`.

var id: StringName = &""
var start: String = ""
## Nome do trecho -> `DialogueNode`.
var nodes: Dictionary = {}


func has_node(node_id: String) -> bool:
	return nodes.has(node_id)


## O trecho com este nome, ou `null`.
func node(node_id: String) -> DialogueNode:
	return nodes.get(node_id) as DialogueNode
