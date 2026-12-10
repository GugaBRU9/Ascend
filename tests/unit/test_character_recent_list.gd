extends TestCase
## A linha "Lugares" da aba Mapa: os mais recentes, sem nome repetido.


func test_a_repeated_name_shows_once_at_its_latest_place() -> void:
	var names := PackedStringArray(["Apartamento", "Rua de casa", "Farmácia", "Rua de casa"])
	assert_eq(
		CharacterMenu.recent_list("Lugares: ", names),
		"Lugares: Apartamento, Farmácia, Rua de casa",
		"a rua de casa da manhã e a do cerco são um lugar só para quem lê"
	)


func test_old_names_become_an_ellipsis_when_the_line_is_full() -> void:
	var names := PackedStringArray()
	for index: int in 40:
		names.append("Lugar número %d" % index)
	var line := CharacterMenu.recent_list("Lugares: ", names)
	assert_true(line.begins_with("Lugares: …"), "os antigos viram …")
	assert_true(line.ends_with("Lugar número 39"), "o mais recente fica")
	assert_true(line.length() <= CharacterMenu.MAX_LINE_LENGTH, "a linha cabe no menu")
