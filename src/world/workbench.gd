class_name Workbench
extends Interactable
## Uma bancada do cenário (CR01): Interagir abre a tela do engaste. Quem abre é o `GameLevel`,
## que escuta `interacted`.


func _init() -> void:
	super()
	prompt = "Usar a bancada"
