extends SceneTree
## Ponto de entrada dos testes.
##
## Uso: `godot --headless --fixed-fps 60 --path . -s res://tests/run_tests.gd` (ou
## `make test`). Sai com código 0 se tudo passar e 1 se houver falha.
##
## Este script não cita nenhuma classe do projeto de propósito: ele é compilado antes de os
## autoloads existirem, e qualquer classe que ele citasse seria compilada junto, falhando
## nas que usam um autoload (como `GameLog`). Por isso o executor de verdade é carregado
## por caminho, só em `_initialize`, quando os autoloads já existem.

const RUNNER_PATH: String = "res://tests/test_runner.gd"

# Guarda o executor para ele não ser liberado enquanto espera os passos de física.
var _runner: RefCounted


func _initialize() -> void:
	var runner_script := load(RUNNER_PATH) as GDScript
	if runner_script == null:
		print("FALHOU  não foi possível carregar %s." % RUNNER_PATH)
		print("RESULTADO: FALHOU")
		quit(1)
		return
	_runner = runner_script.new()
	_runner.call("run", self)
