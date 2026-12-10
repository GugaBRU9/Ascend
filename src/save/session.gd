extends Node
## A partida em curso, entre trocas de cena: o espaço de salvamento em uso, o modo
## permadeath (RF10.1), o tempo de jogo e o save que a próxima cena do jogo deve aplicar.
##
## Autoload `Session`. O menu principal começa ou carrega uma partida aqui e troca de cena;
## o `SaveDirector` da cena do jogo pega o save pendente e grava pelos métodos daqui.

## Emitido a cada gravação bem-sucedida.
signal saved(slot: int)

## Os espaços no disco. Os testes trocam por uma pasta só deles.
var store: SaveStore = SaveStore.new()
## O espaço desta partida, ou -1 (jogo aberto direto, sem passar pelo menu).
var slot: int = -1
var permadeath: bool = false
## Segundos jogados, sem contar pausas.
var playtime: float = 0.0

var _pending: SaveGame


## Começa uma partida nova no espaço `new_slot`, com a história em branco. O save antigo
## do espaço só é trocado quando a partida nova salvar pela primeira vez, logo ao começar.
func start_new(new_slot: int, with_permadeath: bool) -> bool:
	if not SaveStore.is_slot(new_slot):
		return false
	slot = new_slot
	permadeath = with_permadeath
	playtime = 0.0
	_pending = null
	Story.reset()
	return true


## Entrega `game` à próxima cena sem passar pelo disco: é a troca de lugar, que leva o
## grupo como está.
func hand_over(game: SaveGame) -> void:
	_pending = game


## O save pendente, sem entregá-lo.
func peek_pending() -> SaveGame:
	return _pending


## A cena que deve abrir agora: a do lugar do save pendente ou, sem ele (o "Novo jogo"), a
## abertura a frio. Carregar um save nunca passa pela abertura.
func scene_to_open() -> String:
	var place := _pending.level_id if _pending != null else Places.COLD_OPEN
	var path := Places.path_of(place)
	return path if not path.is_empty() else Places.path_of(Places.START)


## Prepara o espaço `from_slot` para a próxima cena do jogo. Devolve falso, com o motivo em
## `problems`, se não há save legível.
func load_slot(from_slot: int, problems: PackedStringArray) -> bool:
	var game := store.read(from_slot, problems)
	if game == null:
		return false
	slot = from_slot
	permadeath = game.permadeath
	playtime = game.playtime
	_pending = game
	return true


## Prepara o espaço salvo por último. Falso se não há nenhum.
func continue_latest(problems: PackedStringArray) -> bool:
	var latest := store.latest()
	if latest < 0:
		problems.append("nenhum jogo salvo")
		return false
	return load_slot(latest, problems)


## Entrega o save pendente uma vez só; depois dele, `null`.
func take_pending() -> SaveGame:
	var game := _pending
	_pending = null
	return game


func has_slot() -> bool:
	return SaveStore.is_slot(slot)


## Grava `game` no espaço da partida, com a data, o tempo de jogo e o modo. Devolve vazio,
## ou o motivo da falha.
func write(game: SaveGame) -> String:
	if not has_slot():
		return "Sem espaço de salvamento: comece pelo menu principal."
	game.saved_at = int(Time.get_unix_time_from_system())
	game.playtime = playtime
	game.permadeath = permadeath
	var failure := store.write(slot, game)
	if failure.is_empty():
		saved.emit(slot)
	else:
		GameLog.error("save", "Falha ao salvar no espaço %d: %s" % [slot + 1, failure])
	return failure


## Morte no modo permadeath: apaga o save da partida e a encerra.
func end_permadeath_run() -> void:
	if has_slot():
		store.erase(slot)
		GameLog.info("save", "Permadeath: espaço %d apagado." % (slot + 1))
	reset()


## Volta ao estado de antes de qualquer partida. Mantém a pasta dos saves.
func reset() -> void:
	slot = -1
	permadeath = false
	playtime = 0.0
	_pending = null
