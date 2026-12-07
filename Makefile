GODOT ?= godot

ifeq ($(OS),Windows_NT)
	PYTHON = python
	VENV_BIN = .venv/Scripts
else
	PYTHON = python3
	VENV_BIN = .venv/bin
endif

.PHONY: run sala import test capturas lint format exportar verificar clean

# Abre o jogo na cena principal.
run:
	$(GODOT) --path .

# Abre direto a sala de testes, fora da historia.
sala:
	$(GODOT) --path . res://src/world/test_arena.tscn

# Gera o cache de classes e recursos (.godot/). Necessario antes do primeiro teste.
import:
	$(GODOT) --headless --path . --import

# Roda os testes unitarios e de fluxo sem abrir janela.
test: import
	$(GODOT) --headless --fixed-fps 60 --path . -s res://tests/run_tests.gd

# Joga a sala de testes sozinho e salva capturas de tela em build/capturas.
# Precisa de janela: nao roda com --headless.
capturas: import
	mkdir -p build/capturas
	touch build/.gdignore
	$(GODOT) --path . --fixed-fps 60 res://tests/visual/visual_check.tscn -- --out=$(CURDIR)/build/capturas

$(VENV_BIN)/gdlint: requirements-dev.txt
	$(PYTHON) -m venv .venv
	$(VENV_BIN)/pip install -r requirements-dev.txt

# Verifica sintaxe, estilo e formatacao do GDScript.
lint: $(VENV_BIN)/gdlint
	$(VENV_BIN)/gdlint src tests
	$(VENV_BIN)/gdformat --check src tests
	$(PYTHON) tools/check_script_cycles.py src tests

format: $(VENV_BIN)/gdlint
	$(VENV_BIN)/gdformat src tests

# Gera os executáveis do Linux e do Windows em build/ (precisa dos modelos de exportação
# do Godot 4.7 instalados: Editor > Gerenciar modelos de exportação).
exportar: import
	mkdir -p build/linux build/windows
	$(GODOT) --headless --path . --export-release "Linux" build/linux/Fragmentos.x86_64
	$(GODOT) --headless --path . --export-release "Windows" build/windows/Fragmentos.exe

# Roda a autoverificação no executável do Linux exportado.
verificar: exportar
	build/linux/Fragmentos.x86_64 --headless --verificar

clean:
	rm -rf .venv .godot build
