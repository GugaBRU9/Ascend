class_name DialogueScript
extends RefCounted
## Um diálogo inteiro: os trechos e por onde começa. Classe de dados montada pelo
## `DialogueLoader` a partir de um arquivo de `data/dialogues`, ou por `from_lines` a partir
## de falas escritas no roteiro de um lugar.

## O trecho único de um diálogo montado por `from_lines`.
const LINES_NODE: String = "falas"

var id: StringName = &""
var start: String = ""
## Nome do trecho -> `DialogueNode`.
var nodes: Dictionary = {}


## Um diálogo de um trecho só, com as falas `lines` em ordem e sem escolhas. As falas nulas
## e as sem texto ficam de fora (o roteiro passa nula a fala de quem não está no grupo).
## O(n) nas falas.
static func from_lines(dialogue_id: StringName, lines: Array[DialogueLine]) -> DialogueScript:
	var node := DialogueNode.new()
	node.id = LINES_NODE
	for line: DialogueLine in lines:
		if line != null and not line.text.strip_edges().is_empty():
			node.lines.append(line)
	var dialogue := DialogueScript.new()
	dialogue.id = dialogue_id
	dialogue.start = LINES_NODE
	dialogue.nodes[LINES_NODE] = node
	return dialogue


## Diz se o diálogo tem alguma fala ou escolha para mostrar no trecho inicial. O(1).
func is_empty() -> bool:
	var first := node(start)
	return (
		first == null
		or (first.lines.is_empty() and first.choices.is_empty() and first.next.is_empty())
	)


func has_node(node_id: String) -> bool:
	return nodes.has(node_id)


## O trecho com este nome, ou `null`.
func node(node_id: String) -> DialogueNode:
	return nodes.get(node_id) as DialogueNode
