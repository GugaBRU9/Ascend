extends SceneTree
## Executor dos testes, sem dependências externas.
##
## Uso: `godot --headless --fixed-fps 60 --path . -s res://tests/run_tests.gd` (ou
## `make test`). Roda os testes unitários de `tests/unit` e os testes de fluxo de
## `tests/flow`, que simulam a entrada e deixam a física andar. Sai com código 0 se tudo
## passar e 1 se houver falha, para servir em automação.

const TEST_DIRS: Array[String] = ["res://tests/unit", "res://tests/flow"]

var _failures: PackedStringArray = PackedStringArray()
var _test_count: int = 0
var _check_count: int = 0


# Roda em `_initialize`, e não em `_init`: só aqui os autoloads do projeto já existem, e
# scripts que citam um deles (como `GameLog`) compilam.
func _initialize() -> void:
	_run_all()


# Corrotina: os testes de fluxo esperam passos de física, então o laço principal da
# engine continua rodando até o `quit` no fim.
func _run_all() -> void:
	var files := _test_files()
	if files.is_empty():
		_failures.append("Nenhum arquivo de teste encontrado.")
	for path: String in files:
		var test_script := load(path) as GDScript
		if test_script == null:
			_failures.append("%s: não foi possível carregar o script." % path)
			continue
		var case := test_script.new() as TestCase
		if case == null:
			_failures.append("%s: o script precisa estender TestCase." % path)
			continue
		await _run_case(case, path.get_file())
	_report()
	quit(1 if not _failures.is_empty() else 0)


func _run_case(case: TestCase, file_name: String) -> void:
	var flow := case as FlowCase
	for method: Dictionary in case.get_method_list():
		var method_name: String = method["name"]
		if not method_name.begins_with("test_"):
			continue
		_test_count += 1
		case.begin_test("%s::%s" % [file_name, method_name])
		if flow != null:
			await flow.begin_flow(self)
		if case.has_method("before_each"):
			case.call("before_each")
		var checks_before := case.checks
		await case.call(method_name)
		# Um teste interrompido por erro de execução não chega às verificações.
		if case.checks == checks_before:
			_failures.append("%s::%s: não fez nenhuma verificação." % [file_name, method_name])
		if flow != null:
			await flow.end_flow()
	_check_count += case.checks
	_failures.append_array(case.failures)


func _test_files() -> PackedStringArray:
	var files := PackedStringArray()
	for dir_path: String in TEST_DIRS:
		var dir := DirAccess.open(dir_path)
		if dir == null:
			continue
		var names := dir.get_files()
		names.sort()
		for file_name: String in names:
			if file_name.begins_with("test_") and file_name.ends_with(".gd"):
				files.append("%s/%s" % [dir_path, file_name])
	return files


func _report() -> void:
	print("")
	for failure: String in _failures:
		print("FALHOU  %s" % failure)
	print("%d testes, %d verificações, %d falhas." % [_test_count, _check_count, _failures.size()])
	print("RESULTADO: %s" % ("FALHOU" if not _failures.is_empty() else "OK"))
