extends TestCase
## Os itens do jogo: todos os arquivos de `data/items` são lidos e válidos, e todo
## tratamento de ferimento (SB05) usa itens que existem.


func test_every_item_file_is_loaded() -> void:
	var items := ItemCatalog.all()
	assert_eq(items.size(), ItemCatalog.PATHS.size(), "todos os arquivos viram itens")
	for item: ItemData in items:
		assert_eq(item.validate().size(), 0, "%s é válido" % item.id)
		assert_true(ItemCatalog.find(item.id) == item, "%s é achado pelo id" % item.id)
		assert_false(item.description.is_empty(), "%s tem descrição (UX05)" % item.id)
		assert_false(item.glyph.is_empty(), "%s tem letras no ícone (RV05)" % item.id)
	assert_true(ItemCatalog.find(&"nao_existe") == null, "um id desconhecido não acha nada")
	assert_eq(ItemCatalog.name_of(&"gaze"), "Gaze", "o nome sai pelo id")
	assert_eq(ItemCatalog.name_of(&"nao_existe"), "nao_existe", "ou o próprio id, se não há item")


# Um arquivo novo esquecido fora da lista fixa some do jogo sem aviso: a pasta e a lista
# precisam bater (no projeto, onde a pasta pode ser lida).
func test_the_item_folder_matches_the_list() -> void:
	var files := DirAccess.get_files_at("res://data/items")
	var listed := 0
	for file_name: String in files:
		if not file_name.ends_with(".tres"):
			continue
		listed += 1
		var path := "res://data/items/" + file_name
		assert_true(ItemCatalog.PATHS.has(path), "%s está na lista do catálogo" % file_name)
	assert_eq(listed, ItemCatalog.PATHS.size(), "e a lista não tem arquivos a mais")


func test_every_treatment_uses_known_medicine() -> void:
	for kind: Injury.Kind in Injury.KINDS:
		var alternatives := Injury.treatments(kind)
		assert_true(alternatives.size() > 0, "%s tem tratamento" % Injury.display_name(kind))
		for alternative: PackedStringArray in alternatives:
			for id: String in alternative:
				var item := ItemCatalog.find(StringName(id))
				assert_true(item != null, "o item %s existe" % id)
				if item != null:
					assert_eq(item.category, ItemData.Category.MEDICINE, "%s é remédio" % id)


func test_water_and_food_of_the_game() -> void:
	assert_eq(ItemCatalog.find(&"garrafa_agua").water_portions, 1, "garrafa: 1 porção")
	assert_true(ItemCatalog.find(&"panela").refillable, "a panela pode ser enchida (SB09)")
	assert_eq(ItemCatalog.find(&"panela").water_portions, 3, "e vale 3 porções")
	assert_eq(ItemCatalog.find(&"balde").water_portions, 6, "o balde vale 6")
	assert_eq(ItemCatalog.find(&"barra_cereal").food_portions, 1, "barra: 1 porção de comida")
	assert_true(ItemCatalog.find(&"curativo").heal_amount > 0.0, "o curativo recupera vida (SB04)")


func test_invalid_values_are_reported() -> void:
	var item := ItemData.new()
	assert_true(item.validate().size() > 0, "sem id, o item é recusado")
	item.id = &"teste"
	assert_eq(item.validate().size(), 0, "com id e os padrões, é aceito")
	item.max_stack = 9
	assert_eq(item.validate().size(), 1, "pilha maior que 5 é recusada (SB06)")
	item.max_stack = 5
	item.water_portions = 3
	assert_eq(item.validate().size(), 1, "mais de uma porção de água não empilha")
	item.water_portions = 0
	item.refillable = true
	assert_eq(item.validate().size(), 1, "recipiente sem água é recusado")
	item.refillable = false
	item.heal_amount = -1.0
	assert_eq(item.validate().size(), 1, "cura negativa é recusada")
	item.heal_amount = 0.0
	item.glyph = "ABC"
	assert_eq(item.validate().size(), 1, "mais de duas letras no ícone é recusado")
