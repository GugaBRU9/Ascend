#!/usr/bin/env python3
"""Procura ciclos de dependência entre os scripts GDScript do projeto.

Um script depende de outro quando usa o `class_name` dele (como tipo, para criar ou para
chamar uma função estática) ou quando o carrega com `preload`, direto ou por uma cena ou
recurso que o usa. Dois scripts que dependem um do outro, mesmo por um caminho longo,
formam um ciclo; no Godot 4 isso pode deixar os dois presos na memória até o jogo fechar.

Uso: python3 tools/check_script_cycles.py [pasta ...]   (padrão: src tests)

Sai com 0 sem ciclos e com 1 listando cada ciclo e as dependências dentro dele. Só lê os
arquivos do projeto: nada é executado.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CLASS_NAME = re.compile(r"^class_name\s+(\w+)", re.MULTILINE)
PRELOAD = re.compile(r'preload\(\s*"res://([^"]+)"\s*\)')
EXTENDS_PATH = re.compile(r'^extends\s+"res://([^"]+)"', re.MULTILINE)
RESOURCE_PATH = re.compile(r'path="res://([^"]+)"')
CAPITALIZED = re.compile(r"\b[A-Z]\w*\b")
COMMENT = re.compile(r"#.*")
STRING = re.compile(r'"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'')


def _code_only(text: str) -> str:
    """Tira textos e comentários, para um nome citado neles não contar como uso."""
    return COMMENT.sub("", STRING.sub('""', text))


def _scripts_in_resource(path: str, memo: dict[str, set[str]], seen: set[str]) -> set[str]:
    """Os scripts que uma cena ou recurso usa, seguindo as cenas e recursos dentro dele."""
    if path.endswith(".gd"):
        return {path}
    if path in memo:
        return memo[path]
    if path in seen:
        return set()
    seen.add(path)
    file = ROOT / path
    found: set[str] = set()
    if file.is_file() and file.suffix in (".tscn", ".tres"):
        for inner in RESOURCE_PATH.findall(file.read_text(encoding="utf-8", errors="ignore")):
            found |= _scripts_in_resource(inner, memo, seen)
    memo[path] = found
    return found


def build_graph(folders: list[str]) -> dict[str, set[str]]:
    """O grafo de dependências: cada script aponta para os scripts de que depende."""
    sources: dict[str, str] = {}
    for folder in folders:
        for file in sorted((ROOT / folder).rglob("*.gd")):
            sources[file.relative_to(ROOT).as_posix()] = file.read_text(encoding="utf-8")
    classes: dict[str, str] = {}
    for path, text in sources.items():
        match = CLASS_NAME.search(text)
        if match:
            classes[match.group(1)] = path
    memo: dict[str, set[str]] = {}
    graph: dict[str, set[str]] = {}
    for path, text in sources.items():
        names = set(CAPITALIZED.findall(_code_only(text)))
        targets = {classes[name] for name in names if name in classes}
        for loaded in PRELOAD.findall(text) + EXTENDS_PATH.findall(text):
            targets |= _scripts_in_resource(loaded, memo, set())
        targets.discard(path)
        graph[path] = {target for target in targets if target in sources}
    return graph


def find_cycles(graph: dict[str, set[str]]) -> list[list[str]]:
    """Os grupos de scripts que dependem uns dos outros (componentes fortes, Tarjan)."""
    index: dict[str, int] = {}
    low: dict[str, int] = {}
    stack: list[str] = []
    on_stack: set[str] = set()
    groups: list[list[str]] = []
    counter = 0
    for start in sorted(graph):
        if start in index:
            continue
        # Busca em profundidade sem recursão: cada item é (nó, dependências restantes).
        work = [(start, iter(sorted(graph[start])))]
        index[start] = low[start] = counter
        counter += 1
        stack.append(start)
        on_stack.add(start)
        while work:
            node, pending = work[-1]
            advanced = False
            for target in pending:
                if target not in index:
                    index[target] = low[target] = counter
                    counter += 1
                    stack.append(target)
                    on_stack.add(target)
                    work.append((target, iter(sorted(graph[target]))))
                    advanced = True
                    break
                if target in on_stack:
                    low[node] = min(low[node], index[target])
            if advanced:
                continue
            work.pop()
            if work:
                parent = work[-1][0]
                low[parent] = min(low[parent], low[node])
            if low[node] == index[node]:
                group = []
                while True:
                    member = stack.pop()
                    on_stack.discard(member)
                    group.append(member)
                    if member == node:
                        break
                if len(group) > 1:
                    groups.append(sorted(group))
    return groups


def main(arguments: list[str]) -> int:
    folders = arguments or ["src", "tests"]
    graph = build_graph(folders)
    cycles = find_cycles(graph)
    if not cycles:
        print(f"Ciclos de dependência: nenhum em {len(graph)} scripts.")
        return 0
    print(f"Ciclos de dependência: {len(cycles)}.")
    for group in cycles:
        members = set(group)
        print(f"- {len(group)} scripts:")
        for path in group:
            inside = sorted(graph[path] & members)
            print(f"    {path} -> {', '.join(inside)}")
    return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
