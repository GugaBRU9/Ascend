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

clean: 
	rm -rf __pycache__
	rm -rf .venv
	