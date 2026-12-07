extends SceneTree
# Diagnóstico temporário: compila um script que só cita uma classe, e sai.


func _initialize() -> void:
	for name: String in OS.get_cmdline_user_args():
		var script := GDScript.new()
		script.source_code = "extends Node\nvar x: %s\n" % name
		print("compilado ", name, " ", script.reload())
	quit()
