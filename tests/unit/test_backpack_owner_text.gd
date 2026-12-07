extends TestCase
## O título de um item na aba da mochila diz de quem ela é, sem "mochila de Você".


func test_the_protagonist_reads_your_backpack() -> void:
	var you := Survivor.new(Player.SURVIVOR_ID, Player.SURVIVOR_NAME, HealthModel.new(100.0))
	assert_eq(BackpackTab.owner_text(you), "sua mochila", "a do protagonista é a sua")


func test_a_companion_is_named() -> void:
	var lia := Survivor.new(&"lia", "Lia", HealthModel.new(80.0))
	assert_eq(BackpackTab.owner_text(lia), "mochila de Lia", "a dos outros leva o nome")
