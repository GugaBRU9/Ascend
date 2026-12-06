extends SceneTree
## Executor dos testes unitários, sem dependências externas.
##
## Uso: `godot --headless --path . -s res://tests/run_tests.gd` (ou `make test`).
## Sai com código 0 se tudo passar e 1 se houver falha, para servir em automação.

const UNIT_DIR := "res://tests/unit"


# Roda em `_initialize`, e não em `_init`: só aqui os autoloads do projeto já existem, e
# scripts que citam um deles (como `GameLog`) compilam.
func _initialize() -> void:
	var failures := PackedStringArray()
	var test_count := 0
	var check_count := 0
	var files := _test_files()
	if files.is_empty():
		failures.append("Nenhum arquivo de teste encontrado em %s." % UNIT_DIR)
	for path: String in files:
		var test_script := load(path) as GDScript
		if test_script == null:
			failures.append("%s: não foi possível carregar o script." % path)
			continue
		var case := test_script.new() as TestCase
		if case == null:
			failures.append("%s: o script precisa estender TestCase." % path)
			continue
		for method: Dictionary in case.get_method_list():
			var method_name: String = method["name"]
			if not method_name.begins_with("test_"):
				continue
			test_count += 1
			case.begin_test("%s::%s" % [path.get_file(), method_name])
			if case.has_method("before_each"):
				case.call("before_each")
			var checks_before := case.checks
			case.call(method_name)
			# Um teste interrompido por erro de execução não chega às verificações.
			if case.checks == checks_before:
				failures.append(
					"%s::%s: não fez nenhuma verificação." % [path.get_file(), method_name]
				)
		check_count += case.checks
		failures.append_array(case.failures)
	_report(test_count, check_count, failures)
	quit(1 if not failures.is_empty() else 0)


func _test_files() -> PackedStringArray:
	var files := PackedStringArray()
	var dir := DirAccess.open(UNIT_DIR)
	if dir == null:
		return files
	for file_name: String in dir.get_files():
		if file_name.begins_with("test_") and file_name.ends_with(".gd"):
			files.append("%s/%s" % [UNIT_DIR, file_name])
	files.sort()
	return files


func _report(test_count: int, check_count: int, failures: PackedStringArray) -> void:
	print("")
	for failure: String in failures:
		print("FALHOU  %s" % failure)
	print("%d testes, %d verificações, %d falhas." % [test_count, check_count, failures.size()])
	print("RESULTADO: %s" % ("FALHOU" if not failures.is_empty() else "OK"))
