GODOT ?= godot

ifeq ($(OS),Windows_NT)
	PYTHON = python
	VENV_BIN = .venv/Scripts
else
	PYTHON = python3
	VENV_BIN = .venv/bin
endif

.PHONY: run import test lint format clean

# Abre o jogo na cena principal.
run:
	$(GODOT) --path .

# Gera o cache de classes e recursos (.godot/). Necessario antes do primeiro teste.
import:
	$(GODOT) --headless --path . --import

# Roda os testes unitarios e de fluxo sem abrir janela.
test: import
	$(GODOT) --headless --fixed-fps 60 --path . -s res://tests/run_tests.gd

$(VENV_BIN)/gdlint: requirements-dev.txt
	$(PYTHON) -m venv .venv
	$(VENV_BIN)/pip install -r requirements-dev.txt

# Verifica sintaxe, estilo e formatacao do GDScript.
lint: $(VENV_BIN)/gdlint
	$(VENV_BIN)/gdlint src tests
	$(VENV_BIN)/gdformat --check src tests

format: $(VENV_BIN)/gdlint
	$(VENV_BIN)/gdformat src tests

clean:
	rm -rf .venv .godot build
