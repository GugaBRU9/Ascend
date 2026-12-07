extends TestCase
## UI01: avisos no canto da tela, no máximo 3 ao mesmo tempo, cada um por 3 s.

var _queue: NoticeQueue


func before_each() -> void:
	_queue = NoticeQueue.new()


func test_shows_up_to_three_at_once() -> void:
	assert_true(_queue.push("um"), "o primeiro aviso muda a tela")
	_queue.push("dois")
	_queue.push("três")
	assert_false(_queue.push("quatro"), "o quarto não entra na tela")
	assert_eq(_queue.shown(), PackedStringArray(["um", "dois", "três"]), "três na tela")
	assert_eq(_queue.waiting_count(), 1, "e um esperando")


func test_each_notice_leaves_after_three_seconds() -> void:
	_queue.push("um")
	for _tick: int in 170:
		_queue.tick(TICK)
	assert_eq(_queue.shown().size(), 1, "aos 2,8 s ainda está na tela")
	var changed := false
	for _tick: int in 15:
		changed = _queue.tick(TICK) or changed
	assert_true(changed, "a saída é avisada")
	assert_eq(_queue.shown().size(), 0, "aos 3 s saiu")


func test_waiting_notices_take_the_free_place() -> void:
	for text: String in ["um", "dois", "três", "quatro", "cinco"]:
		_queue.push(text)
	for _tick: int in 185:
		_queue.tick(TICK)
	assert_eq(_queue.shown(), PackedStringArray(["quatro", "cinco"]), "os que esperavam entram")
	assert_eq(_queue.waiting_count(), 0, "e a espera esvazia")


func test_a_waiting_notice_hurries_the_oldest_one() -> void:
	for text: String in ["um", "dois", "três", "quatro"]:
		_queue.push(text)
	for _tick: int in 54:
		_queue.tick(TICK)
	assert_eq(_queue.shown(), PackedStringArray(["dois", "três", "quatro"]), "o mais antigo sai")
	assert_eq(_queue.waiting_count(), 0, "e quem esperava entra em menos de 1 s")
	for _tick: int in 100:
		_queue.tick(TICK)
	assert_eq(_queue.shown().size(), 3, "sem ninguém esperando, os outros ficam os 3 s")
	_queue.clear()
	for index: int in 9:
		_queue.push("aviso %d" % index)
	for _tick: int in 150:
		_queue.tick(TICK)
	assert_eq(_queue.waiting_count(), 0, "com vários esperando, a fila anda mais depressa")
	assert_true(_queue.shown().has("aviso 8"), "e o último aparece em menos de 2,5 s")


func test_repeated_and_empty_notices() -> void:
	_queue.push("um")
	for _tick: int in 120:
		_queue.tick(TICK)
	assert_false(_queue.push("um"), "um aviso igual ao da tela não aparece duas vezes")
	for _tick: int in 120:
		_queue.tick(TICK)
	assert_eq(_queue.shown().size(), 1, "mas renova o tempo dele")
	assert_false(_queue.push("   "), "um aviso vazio é ignorado")
	_queue.push("x".repeat(200))
	assert_eq(_queue.shown()[1].length(), NoticeQueue.MAX_TEXT_LENGTH, "um aviso longo é cortado")
	var tip := "Na mochila, escolha um remédio e use em você ou num companheiro."
	_queue.clear()
	_queue.push(tip)
	assert_eq(_queue.shown()[0], tip, "mas as dicas do jogo cabem inteiras")


func test_the_waiting_line_has_a_limit() -> void:
	for index: int in 40:
		_queue.push("aviso %d" % index)
	assert_eq(_queue.waiting_count(), NoticeQueue.MAX_WAITING, "a espera não cresce sem limite")
	_queue.clear()
	assert_eq(_queue.shown().size() + _queue.waiting_count(), 0, "clear esvazia tudo")
