class_name InjurySet
extends RefCounted
## Os ferimentos que uma pessoa tem agora (SB05) e o efeito somado deles.
##
## Regra pura. Cada tipo de ferimento entra uma vez só; quem usa os multiplicadores é o
## protagonista (esquiva e ataque), o companheiro e a vida de cada um.

signal changed

var _kinds: Array[Injury.Kind] = []


## Acrescenta um ferimento. Devolve falso se a pessoa já tinha esse.
func add(kind: Injury.Kind) -> bool:
	if _kinds.has(kind):
		return false
	_kinds.append(kind)
	changed.emit()
	return true


## Tira um ferimento tratado. Devolve falso se a pessoa não tinha esse.
func remove(kind: Injury.Kind) -> bool:
	if not _kinds.has(kind):
		return false
	_kinds.erase(kind)
	changed.emit()
	return true


func has(kind: Injury.Kind) -> bool:
	return _kinds.has(kind)


func is_empty() -> bool:
	return _kinds.is_empty()


func count() -> int:
	return _kinds.size()


## Os ferimentos, na ordem em que apareceram. A lista é uma cópia.
func kinds() -> Array[Injury.Kind]:
	var copy: Array[Injury.Kind] = []
	copy.assign(_kinds)
	return copy


## Os ids dos ferimentos, para o salvamento.
func to_list() -> Array[String]:
	var ids: Array[String] = []
	for kind: Injury.Kind in _kinds:
		ids.append(Injury.IDS[kind])
	return ids


## Troca os ferimentos pelos de uma lista salva. Id desconhecido ou repetido fica de fora e
## vai para `problems`.
func restore(data: Variant, problems: PackedStringArray) -> void:
	_kinds.clear()
	if not data is Array:
		problems.append("ferimentos não são uma lista")
	else:
		for entry: Variant in data as Array:
			var kind := Injury.from_id(entry as String) if entry is String else -1
			if kind < 0 or _kinds.has(kind):
				problems.append("ferimento inválido ignorado")
			else:
				_kinds.append(kind as Injury.Kind)
	changed.emit()


func clear() -> void:
	if _kinds.is_empty():
		return
	_kinds.clear()
	changed.emit()


## Os nomes dos ferimentos, separados por " · ", ou vazio.
func summary() -> String:
	var names := PackedStringArray()
	for kind: Injury.Kind in _kinds:
		names.append(Injury.display_name(kind))
	return " · ".join(names)


## Multiplica o tempo de recarga da esquiva.
func dodge_recharge_scale() -> float:
	return Injury.DODGE_RECHARGE_SCALE if has(Injury.Kind.STRAINED_BACK) else 1.0


## Multiplica o dano do ataque.
func attack_damage_scale() -> float:
	return Injury.ATTACK_DAMAGE_SCALE if has(Injury.Kind.CUT) else 1.0


## Multiplica o tempo para o golpe carregado ficar pronto.
func charge_time_scale() -> float:
	return Injury.CHARGE_TIME_SCALE if has(Injury.Kind.BURN) else 1.0


## Multiplica a vida máxima.
func max_health_scale() -> float:
	return Injury.MAX_HEALTH_SCALE if has(Injury.Kind.SCRATCH) else 1.0
