extends Node
## Registra o esquema de controles (`InputScheme`) no `InputMap` da engine ao iniciar.
##
## Autoload `InputSetup`. Roda antes da cena principal, então qualquer nó já encontra as
## ações registradas.


func _enter_tree() -> void:
	var scheme := InputScheme.build()
	for action: StringName in scheme:
		_register(action, scheme[action])
	GameLog.info("input", "Esquema de controles registrado: %d ações." % scheme.size())


func _register(action: StringName, events: Array) -> void:
	if InputMap.has_action(action):
		InputMap.action_erase_events(action)
	else:
		InputMap.add_action(action, InputScheme.STICK_DEADZONE)
	for event: InputEvent in events:
		InputMap.action_add_event(action, event)
