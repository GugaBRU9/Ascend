class_name TestRunner
extends RefCounted
## Executor dos testes, sem dependências externas.
##
## Roda os testes unitários de `tests/unit` e os testes de fluxo de `tests/flow`, que
## simulam a entrada e deixam a física andar. É criado por `tests/run_tests.gd`.

const TEST_DIRS: Array[String] = ["res://tests/unit", "res://tests/flow"]
## Quadros que um teste pode levar. Um erro de execução depois de um `await` abandona o
## teste no meio, e sem este limite o executor esperaria para sempre.
const TEST_FRAME_LIMIT: int = 3600
## Argumento que limita os arquivos de teste: `-- --so=places`.
const ONLY_ARGUMENT: String = "--so="

var _failures: PackedStringArray = PackedStringArray()
var _test_count: int = 0
var _check_count: int = 0


## Roda todos os testes e encerra a engine com código 0 (tudo passou) ou 1 (houve falha).
## Corrotina: os testes de fluxo esperam passos de física, então o laço principal da
## engine continua rodando até o `quit` no fim.
func run(tree: SceneTree) -> void:
	# Nenhum teste grava na pasta de saves de quem joga.
	Session.store = TestSaves.store()
	var files := _test_files()
	if files.is_empty():
		_failures.append("Nenhum arquivo de teste encontrado.")
	for path: String in files:
		var test_script := load(path) as GDScript
		# Com erro de compilação, `load` ainda devolve o script, mas ele não instancia.
		if test_script == null or not test_script.can_instantiate():
			_failures.append("%s: não foi possível carregar o script (erro de compilação?)." % path)
			continue
		var case := test_script.new() as TestCase
		if case == null:
			_failures.append("%s: o script precisa estender TestCase." % path)
			continue
		await _run_case(case, path.get_file(), tree)
	_report()
	tree.quit(1 if not _failures.is_empty() else 0)


func _run_case(case: TestCase, file_name: String, tree: SceneTree) -> void:
	var flow := case as FlowCase
	for method: Dictionary in case.get_method_list():
		var method_name: String = method["name"]
		if not method_name.begins_with("test_"):
			continue
		_test_count += 1
		case.begin_test("%s::%s" % [file_name, method_name])
		if flow != null:
			await flow.begin_flow(tree)
		if case.has_method("before_each"):
			case.call("before_each")
		var checks_before := case.checks
		var finished := await _run_with_limit(case, method_name, tree)
		if not finished:
			_failures.append(
				(
					"%s::%s: não terminou em %d quadros (erro de execução ou espera sem fim)."
					% [file_name, method_name, TEST_FRAME_LIMIT]
				)
			)
		# Um teste interrompido por erro de execução não chega às verificações.
		elif case.checks == checks_before:
			_failures.append("%s::%s: não fez nenhuma verificação." % [file_name, method_name])
		if flow != null:
			await flow.end_flow()
	_check_count += case.checks
	_failures.append_array(case.failures)


# Roda o teste sem esperar por ele direto: espera quadros até ele avisar que acabou ou
# até o limite. Devolve falso se ele não acabou.
func _run_with_limit(case: TestCase, method_name: String, tree: SceneTree) -> bool:
	var state := {"done": false}
	_call_and_mark(case, method_name, state)
	var waited := 0
	while not state["done"] and waited < TEST_FRAME_LIMIT:
		await tree.process_frame
		waited += 1
	return state["done"]


func _call_and_mark(case: TestCase, method_name: String, state: Dictionary) -> void:
	await case.call(method_name)
	state["done"] = true


func _test_files() -> PackedStringArray:
	var only := _only_filter()
	var files := PackedStringArray()
	for dir_path: String in TEST_DIRS:
		var dir := DirAccess.open(dir_path)
		if dir == null:
			continue
		var names := dir.get_files()
		names.sort()
		for file_name: String in names:
			if not (file_name.begins_with("test_") and file_name.ends_with(".gd")):
				continue
			if only.is_empty() or file_name.contains(only):
				files.append("%s/%s" % [dir_path, file_name])
	return files


# `-- --so=trecho` roda só os arquivos de teste com `trecho` no nome. Vazio: todos.
func _only_filter() -> String:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(ONLY_ARGUMENT):
			return argument.trim_prefix(ONLY_ARGUMENT)
	return ""


func _report() -> void:
	print("")
	for failure: String in _failures:
		print("FALHOU  %s" % failure)
	print("%d testes, %d verificações, %d falhas." % [_test_count, _check_count, _failures.size()])
	print("RESULTADO: %s" % ("FALHOU" if not _failures.is_empty() else "OK"))
