extends GameLevel
## Cena 2, parte 1: o corredor do prédio, às 7h20. Ensina o diálogo com escolhas.
##
## A Dona Zélia rega as samambaias no caminho da escada e puxa conversa: uma conversa curta
## e obrigatória, com duas respostas (nas duas ela manda o protagonista comer). O elevador
## está quebrado: a saída é a escada, que leva à rua.

const TITLE: String = "Dia 0, 7h20"
const TITLE_SECONDS: float = 1.6
const FADE: float = 0.8
const TAKE_THE_BUS: StringName = &"pegar_onibus"
## O marco de quem já passou pelo corredor: a abertura não se repete.
const ARRIVED_MILESTONE: StringName = &"marco_saiu_de_casa"
const ZELIA_DIALOGUE: String = "zelia_bom_dia"
## O marco posto pela conversa: com ele, passar por ela não abre a conversa de novo.
const ZELIA_FLAG: StringName = &"zelia_bom_dia"


func _setup() -> void:
	(piece("PertoDaZelia") as TriggerZone).entered.connect(_on_near_zelia)


func _start() -> void:
	if Story.state.has_flag(ARRIVED_MILESTONE):
		return
	var stairs := piece("DescerEscada") as Node2D
	var target := stairs.global_position / GameConfig.PX_PER_M
	Story.set_objective(Objective.new(TAKE_THE_BUS, "Pegue o ônibus para a faculdade.").at(target))
	Story.reach_milestone(ARRIVED_MILESTONE)
	_play_opening()


func _play_opening() -> void:
	cutscene.set_control(false)
	cutscene.cover()
	cutscene.show_title(TITLE)
	await cutscene.wait(TITLE_SECONDS)
	cutscene.clear_title()
	await cutscene.fade_in(FADE)
	cutscene.set_control(true)


# A Dona Zélia está no caminho da escada: passar por ela abre a conversa, uma vez só, como
# falar com ela (ela também entra no Diário).
func _on_near_zelia(_by: Player) -> void:
	if Story.state.has_flag(ZELIA_FLAG) or dialogue_box.is_open():
		return
	var zelia := piece("Zelia") as Npc
	if zelia != null:
		Story.state.meet(zelia.npc_id, zelia.display_name)
	talk(ZELIA_DIALOGUE)
