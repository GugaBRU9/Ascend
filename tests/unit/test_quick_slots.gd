extends TestCase
## UI09: 4 atalhos de item rápido. Cada um guarda um tipo de item, e um item fica em no
## máximo um atalho.

var _slots: QuickSlots


func before_each() -> void:
	_slots = QuickSlots.new()


func test_starts_empty() -> void:
	assert_true(_slots.is_empty(), "nenhum atalho definido")
	assert_eq(_slots.id_at(0), &"", "atalho vazio")
	assert_eq(_slots.id_at(9), &"", "um atalho que não existe também")
	assert_eq(_slots.slot_of(&"curativo"), QuickSlots.NONE, "e o item não está em nenhum")


func test_an_item_stays_in_one_slot_only() -> void:
	assert_true(_slots.assign(0, &"curativo"), "o item entra no atalho 1")
	assert_true(_slots.assign(2, &"curativo"), "posto no atalho 3")
	assert_eq(_slots.id_at(0), &"", "ele sai do atalho 1")
	assert_eq(_slots.slot_of(&"curativo"), 2, "e fica só no 3")
	assert_false(_slots.assign(7, &"gaze"), "um atalho que não existe é recusado")
	assert_false(_slots.assign(1, &""), "e um item vazio também")
	assert_true(_slots.unassign(&"curativo"), "o item pode sair do atalho")
	assert_true(_slots.is_empty(), "e os atalhos voltam a ficar vazios")


func test_cycling_walks_through_the_free_slots() -> void:
	_slots.assign(1, &"gaze")
	assert_eq(_slots.cycle(&"curativo", 1), 0, "de nenhum, o item vai para o atalho 1")
	assert_eq(_slots.cycle(&"curativo", 1), 2, "depois pula o 2, que é de outro item")
	assert_eq(_slots.cycle(&"curativo", 1), 3, "depois o 4")
	assert_eq(_slots.cycle(&"curativo", 1), QuickSlots.NONE, "e de novo nenhum")
	assert_eq(_slots.id_at(1), &"gaze", "o outro item não saiu do lugar")
	_slots.assign(3, &"curativo")
	assert_eq(_slots.cycle(&"curativo", -1), 2, "para trás, do 4 vai ao 3")
	assert_eq(_slots.cycle(&"curativo", -1), 0, "e pula o 2 de novo")
	assert_eq(_slots.cycle(&"curativo", -1), QuickSlots.NONE, "até sair dos atalhos")
