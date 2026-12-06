extends Node
## Demonstração roteirizada da sala de testes, com capturas de tela.
##
## Não é um teste automático: serve para conferir a aparência a olho (CA02). Ela joga a
## sala de testes com entrada simulada e salva uma imagem em cada momento importante.
##
## Uso: `godot --path . --fixed-fps 60 res://tests/visual/visual_check.tscn -- --out=PASTA`
## Sem `--out`, as imagens vão para `user://capturas`. Precisa de janela (não roda com
## `--headless`, que não desenha nada).

const ARENA_SCENE: PackedScene = preload("res://src/world/test_arena.tscn")
const COMMON_PATH: String = "res://data/enemies/infectado_comum.tres"
const DOG_PATH: String = "res://data/enemies/cao_infectado.tres"
const OUT_PREFIX: String = "--out="
const DEFAULT_OUT_DIR: String = "user://capturas"
const THUMBNAIL_SIZE := Vector2i(640, 360)
const THUMBNAIL_QUALITY: float = 0.6
## Limite de espera, em passos de física, por um acontecimento do roteiro.
const WAIT_LIMIT: int = 400

var _out_dir: String = DEFAULT_OUT_DIR
var _player: Player
var _field: EnemyField
var _count: int = 0


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(OUT_PREFIX):
			_out_dir = argument.substr(OUT_PREFIX.length())
	var problem := DirAccess.make_dir_recursive_absolute(_out_dir)
	if problem != OK:
		GameLog.error("capturas", "Falha ao criar a pasta das capturas (erro %d)." % problem)
		get_tree().quit(1)
		return
	var arena := ARENA_SCENE.instantiate()
	add_child(arena)
	for child: Node in arena.get_children():
		if child is Player:
			_player = child as Player
		elif child is EnemyField:
			_field = child as EnemyField
	if _player == null or _field == null:
		GameLog.error("capturas", "A sala de testes não tem protagonista ou campo de infectados.")
		get_tree().quit(1)
		return
	await _play()
	GameLog.info("capturas", "Capturas salvas: %d." % _count)
	get_tree().quit(0)


# O roteiro: movimento, esquiva, golpe, aviso de ataque, golpe carregado e o cão.
func _play() -> void:
	await _frames(30)
	await _capture("inicio")
	# Para a esquerda, onde há espaço livre para a luta que vem depois.
	Input.action_press(InputScheme.MOVE_LEFT)
	await _frames(4)
	await _capture("acelerando")
	await _frames(12)
	await _tap(InputScheme.DODGE)
	await _frames(7)
	await _capture("esquiva")
	Input.action_release(InputScheme.MOVE_LEFT)
	await _frames(40)

	InputDevice.current = InputDevice.Device.GAMEPAD
	_player.aim_direction = Vector2.RIGHT
	# Um infectado comum com mais vida, para aguentar o roteiro inteiro.
	var tough := (load(COMMON_PATH) as InfectedData).duplicate() as InfectedData
	tough.max_health = 200.0
	var infected := _field.spawn(tough, _player.position_m() + Vector2(2.0, 0.0))
	await _frames(2)
	await _tap(InputScheme.ATTACK)
	await _frames(5)
	await _capture("golpe_certeiro")
	await _wait_for(func() -> bool: return infected.brain.windup_ratio() > 0.6)
	await _capture("aviso_do_ataque")
	await _wait_for(func() -> bool: return infected.brain.state == InfectedBrain.State.RECOVER)

	_player.aim_direction = (infected.position_m() - _player.position_m()).normalized()
	Input.action_press(InputScheme.ATTACK)
	await _wait_for(func() -> bool: return _player.charge_ratio() > 0.5)
	await _capture("carregando")
	await _wait_for(func() -> bool: return _player.charge_ratio() >= 1.0)
	_player.aim_direction = (infected.position_m() - _player.position_m()).normalized()
	Input.action_release(InputScheme.ATTACK)
	await _frames(7)
	await _capture("golpe_carregado")
	await _frames(25)
	await _capture("derrubado")

	# Acima do protagonista: o cão nasce virado para baixo e já o vê.
	var dog_data := load(DOG_PATH) as InfectedData
	var dog := _field.spawn(dog_data, _player.position_m() + Vector2(0.0, -2.8))
	await _wait_for(func() -> bool: return dog.brain.windup_ratio() > 0.5)
	await _capture("cao_preparando_o_bote")
	await _wait_for(func() -> bool: return dog.brain.state == InfectedBrain.State.RECOVER)
	await _frames(2)
	await _capture("depois_do_bote")


func _frames(count: int) -> void:
	for _frame: int in count:
		await get_tree().physics_frame
	await get_tree().process_frame


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await _frames(1)
	Input.action_release(action)


# Espera a condição valer, até o limite. Se não valer, o roteiro segue assim mesmo, e a
# captura mostra o que houve.
func _wait_for(condition: Callable) -> void:
	for _frame: int in WAIT_LIMIT:
		if condition.call():
			return
		await _frames(1)
	GameLog.warning("capturas", "Um momento do roteiro não aconteceu a tempo.")


# Salva a tela em tamanho cheio (PNG) e uma miniatura (JPG), numeradas na ordem.
func _capture(label: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		GameLog.error("capturas", "Sem imagem para salvar em '%s'." % label)
		return
	_count += 1
	var base := "%s/%02d_%s" % [_out_dir, _count, label]
	var problem := image.save_png(base + ".png")
	if problem != OK:
		GameLog.error("capturas", "Falha ao salvar a captura '%s' (erro %d)." % [label, problem])
		return
	image.resize(THUMBNAIL_SIZE.x, THUMBNAIL_SIZE.y, Image.INTERPOLATE_LANCZOS)
	image.save_jpg(base + ".mini.jpg", THUMBNAIL_QUALITY)
