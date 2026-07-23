ifeq ($(OS),Windows_NT)
	PYTHON = python
	PIP = .venv/Scripts/pip
	VENV_PYTHON = .venv/Scripts/python
else
	PYTHON = python3
	PIP = .venv/bin/pip
	VENV_PYTHON = .venv/bin/python
endif

venv: requirements.txt

	$(PYTHON) -m venv .venv
	$(PIP) install -r requirements.txt

run: venv
	$(VENV_PYTHON) main.py

test: venv
	$(VENV_PYTHON) -m unittest discover -s tests

clean:
	find . -path './.venv' -prune -o -name '__pycache__' -type d -exec rm -rf {} +
	rm -rf .venv
