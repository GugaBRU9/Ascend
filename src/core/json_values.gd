class_name JsonValues
extends RefCounted
## Leitura segura de valores vindos de JSON (opções, evolução e saves). O JSON entrega todo
## número como real e qualquer campo pode ter o tipo errado: aqui só passa o que é do tipo
## e da faixa esperados. Só funções estáticas.

## Maior inteiro aceito. Bem abaixo do limite de 64 bits, então nunca estoura (CD03).
const MAX_WHOLE: float = 1e15


## Verdadeiro para um inteiro, ou um real finito sem parte decimal, dentro de `MAX_WHOLE`.
static func is_whole(value: Variant) -> bool:
	if value is int:
		return absi(value as int) < int(MAX_WHOLE)
	if value is float:
		var number := value as float
		return is_finite(number) and number == floorf(number) and absf(number) < MAX_WHOLE
	return false


## O inteiro em `value`, ou `fallback` se não for um inteiro válido.
static func whole(value: Variant, fallback: int) -> int:
	return int(value) if is_whole(value) else fallback


## O número finito em `value`, ou `fallback`.
static func number(value: Variant, fallback: float) -> float:
	if value is int or (value is float and is_finite(value as float)):
		return float(value)
	return fallback


## O texto em `value`, sem espaços nas pontas e cortado em `max_length`, ou `fallback`.
static func text(value: Variant, max_length: int, fallback: String = "") -> String:
	return (value as String).strip_edges().left(max_length) if value is String else fallback
