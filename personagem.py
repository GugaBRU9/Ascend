class Personagem:
    def __init__(self, nome, STR, VIT, AGI, INT, CHA, WIS, classe):
        self._nome = nome
        self._atributos = {
            "STR": STR,
            "VIT": VIT,
            "AGI": AGI,
            "INT": INT,
            "CHA": CHA,
            "WIS": WIS
        }
        self._classe = classe

    def __str__(self):
        return {
            "nome": self._nome,
            "classe": self._classe,
            "atributos": self._atributos
        }
