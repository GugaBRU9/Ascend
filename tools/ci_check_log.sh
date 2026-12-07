#!/usr/bin/env bash
# Confere a saída de um comando do Godot guardada em arquivo.
#
# Uso: tools/ci_check_log.sh <arquivo-de-log> <nome-da-etapa> [texto-obrigatorio]
#
# Falha se o log tiver erro de script, se a engine avisar de objetos ou recursos presos na
# memória ao fechar (vazamentos) ou se faltar o texto obrigatório. Quando roda no
# GitHub Actions, publica as linhas de erro como anotação da verificação, para o motivo
# da falha aparecer sem precisar abrir o log inteiro.
set -euo pipefail

log_file="$1"
step_name="$2"
required_text="${3:-}"

if [ ! -f "$log_file" ]; then
	echo "::error title=${step_name}::Arquivo de log não encontrado."
	exit 1
fi

problems="$(grep -nE 'SCRIPT ERROR|Parse Error|Compile Error|Failed to load script|FALHOU|Invalid call|Invalid access|Nonexistent function|leaked at exit|still in use at exit' "$log_file" | head -n 40 || true)"

if [ -n "$required_text" ] && ! grep -qF "$required_text" "$log_file"; then
	problems="${problems}"$'\n'"Texto esperado ausente: ${required_text}"
	problems="${problems}"$'\n'"Fim do log:"$'\n'"$(tail -n 25 "$log_file")"
fi

if [ -z "$problems" ]; then
	echo "${step_name}: sem erros."
	exit 0
fi

echo "${step_name}: erros encontrados."
echo "$problems"
# Anotações aceitam várias linhas quando a quebra é escrita como %0A.
escaped="${problems//'%'/'%25'}"
escaped="${escaped//$'\r'/'%0D'}"
escaped="${escaped//$'\n'/'%0A'}"
echo "::error title=${step_name}::${escaped}"
exit 1
