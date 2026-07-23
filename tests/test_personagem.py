import unittest

from personagem import Personagem


class PersonagemTest(unittest.TestCase):
    def test_str_returns_text(self):
        personagem = Personagem("Aria", 1, 2, 3, 4, 5, 6, "Guerreira")

        resultado = str(personagem)

        self.assertIsInstance(resultado, str)
        self.assertIn("Aria", resultado)
        self.assertIn("Guerreira", resultado)
        self.assertIn("STR: 1", resultado)

    def test_to_dict_returns_structured_data(self):
        personagem = Personagem("Aria", 1, 2, 3, 4, 5, 6, "Guerreira")

        self.assertEqual(
            personagem.to_dict(),
            {
                "nome": "Aria",
                "classe": "Guerreira",
                "atributos": {
                    "STR": 1,
                    "VIT": 2,
                    "AGI": 3,
                    "INT": 4,
                    "CHA": 5,
                    "WIS": 6,
                },
            },
        )

    def test_rejects_invalid_data(self):
        with self.assertRaises(ValueError):
            Personagem("", 1, 2, 3, 4, 5, 6, "Guerreira")

        with self.assertRaises(ValueError):
            Personagem("Aria", True, 2, 3, 4, 5, 6, "Guerreira")

    def test_clamps_attributes_to_valid_range(self):
        personagem = Personagem("Aria", -1, 2, 10, 11, 0, 99, "Guerreira")

        self.assertEqual(
            personagem.atributos,
            {
                "STR": 0,
                "VIT": 2,
                "AGI": 10,
                "INT": 10,
                "CHA": 0,
                "WIS": 10,
            },
        )


if __name__ == "__main__":
    unittest.main()
