from dataclasses import dataclass


MIN_ATTRIBUTE_VALUE = 0
MAX_ATTRIBUTE_VALUE = 10


@dataclass(frozen=True)
class Personagem:
    nome: str
    STR: int
    VIT: int
    AGI: int
    INT: int
    CHA: int
    WIS: int
    classe: str

    def __post_init__(self):
        if not isinstance(self.nome, str) or not self.nome.strip():
            raise ValueError("nome deve ser um texto nao vazio")

        if not isinstance(self.classe, str) or not self.classe.strip():
            raise ValueError("classe deve ser um texto nao vazio")

        for atributo, valor in self.atributos.items():
            if type(valor) is not int:
                raise ValueError(f"{atributo} deve ser um inteiro")

            valor_clampado = min(
                max(valor, MIN_ATTRIBUTE_VALUE),
                MAX_ATTRIBUTE_VALUE,
            )
            object.__setattr__(self, atributo, valor_clampado)

    @property
    def atributos(self):
        return {
            "STR": self.STR,
            "VIT": self.VIT,
            "AGI": self.AGI,
            "INT": self.INT,
            "CHA": self.CHA,
            "WIS": self.WIS,
        }

    def to_dict(self):
        return {
            "nome": self.nome,
            "classe": self.classe,
            "atributos": self.atributos,
        }

    def __str__(self):
        atributos = ", ".join(
            f"{nome}: {valor}" for nome, valor in self.atributos.items()
        )
        return f"{self.nome} ({self.classe}) - {atributos}"
