extends SceneTree
# Diagnóstico temporário: carrega um script e sai, para ver se o carregamento vaza.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for path: String in args:
		var script := load(path)
		print("carregado ", path, " ", script != null)
	quit()
