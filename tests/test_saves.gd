class_name TestSaves
extends RefCounted
## As pastas de save dos testes, longe dos saves de quem joga, e a limpeza delas.

const SLOTS: String = "user://testes/saves"
const EXPORTS: String = "user://testes/exportados"


## Um `SaveStore` nas pastas dos testes.
static func store() -> SaveStore:
	return SaveStore.new(SLOTS, EXPORTS)


## Apaga os arquivos das duas pastas dos testes.
static func clear() -> void:
	for folder_path: String in [SLOTS, EXPORTS]:
		var folder := DirAccess.open(folder_path)
		if folder == null:
			continue
		for file_name: String in folder.get_files():
			DirAccess.remove_absolute(folder_path.path_join(file_name))
