extends TestCase
## CD03: valores lidos de JSON passam só com o tipo e a faixa certos.


func test_whole_numbers() -> void:
	assert_true(JsonValues.is_whole(3), "inteiro vale")
	assert_true(JsonValues.is_whole(3.0), "real sem parte decimal vale (o JSON lê assim)")
	assert_false(JsonValues.is_whole(3.5), "com parte decimal, não")
	assert_false(JsonValues.is_whole(INF), "infinito, não")
	assert_false(JsonValues.is_whole(NAN), "NaN, não")
	assert_false(JsonValues.is_whole(1e20), "grande demais, não (não estoura)")
	assert_false(JsonValues.is_whole("3"), "texto, não")
	assert_eq(JsonValues.whole(4.0, -1), 4, "lê o inteiro")
	assert_eq(JsonValues.whole(null, -1), -1, "ou devolve o padrão")


func test_numbers_and_texts() -> void:
	assert_almost(JsonValues.number(2, 0.0), 2.0, "inteiro vira real", 0.0001)
	assert_almost(JsonValues.number(NAN, 7.0), 7.0, "NaN cai no padrão", 0.0001)
	assert_almost(JsonValues.number("2", 7.0), 7.0, "texto cai no padrão", 0.0001)
	assert_eq(JsonValues.text("  oi  ", 10), "oi", "tira os espaços das pontas")
	assert_eq(JsonValues.text("abcdef", 3), "abc", "corta no limite")
	assert_eq(JsonValues.text(5, 3, "x"), "x", "não texto cai no padrão")
