class_name WaterTap
extends Interactable
## Uma torneira (SB09): Interagir enche os recipientes do grupo. A água que ela ainda dá
## pode acabar (`water_left`); negativa, nunca acaba.

signal ran_dry
## Pedido de conversa com o comentário do protagonista; quem atende é o `GameLevel`.
signal remarked(lines: Array[DialogueLine])

## O que o protagonista diz ao tentar encher numa torneira seca.
const DRY_COMMENT: String = "Secou."

## Porções de água que a torneira ainda dá. Negativo: sem fim.
@export var water_left: int = -1

## O grupo cujos recipientes enche.
var party: Party


func _init() -> void:
	super()
	prompt = "Encher recipientes"
	interacted.connect(_on_interacted)


func is_dry() -> bool:
	return water_left == 0


## Gasta até `amount` porções sem recipiente (encher a pia, a bacia). Devolve quanto saiu;
## secar avisa `ran_dry`.
func take(amount: int) -> int:
	if is_dry() or amount <= 0:
		return 0
	var taken := amount if water_left < 0 else mini(amount, water_left)
	if water_left > 0:
		water_left -= taken
		if is_dry():
			ran_dry.emit()
	return taken


func _on_interacted(_by: Player) -> void:
	if is_dry():
		var lines: Array[DialogueLine] = [DialogueLine.of(Player.SURVIVOR_NAME, DRY_COMMENT)]
		remarked.emit(lines)
		return
	if party == null:
		GameLog.error("agua", "%s: sem grupo, nada para encher." % name)
		return
	var added := RestRule.refill(party.survivors(), water_left)
	if water_left > 0:
		water_left = maxi(water_left - added, 0)
	if added > 0:
		Notices.post("Recipientes cheios: +%d de água" % added)
	else:
		Notices.post("Nenhum recipiente para encher")
	if is_dry():
		ran_dry.emit()
