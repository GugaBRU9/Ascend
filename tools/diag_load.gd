extends SceneTree
# Diagnóstico temporário: compila uma variante da sala de testes, e sai.


func _initialize() -> void:
	for path: String in OS.get_cmdline_user_args():
		var script := GDScript.new()
		script.source_code = FileAccess.get_file_as_string(path)
		print("compilado ", path, " ", script.reload())
	quit()
