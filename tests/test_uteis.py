import unittest
from unittest.mock import patch

from uteis import roll_dice, rollem


class UteisTest(unittest.TestCase):
    def test_roll_dice_returns_highest_roll_by_default(self):
        with patch("uteis.random.randint", side_effect=[2, 5, 3]):
            self.assertEqual(roll_dice(6, 3), [5, [2, 5, 3]])

    def test_roll_dice_can_sum_all_rolls(self):
        with patch("uteis.random.randint", side_effect=[2, 5, 3]):
            self.assertEqual(roll_dice(6, 3, sum_all=True), [10, [2, 5, 3]])

    def test_rollem_parses_valid_commands(self):
        with patch("uteis.random.randint", side_effect=[2, 5]):
            self.assertEqual(rollem("2d6"), [5, [2, 5]])

        with patch("uteis.random.randint", side_effect=[2, 5]):
            self.assertEqual(rollem("2#d6"), [7, [2, 5]])

    def test_rollem_rejects_invalid_commands(self):
        for cmd in ["2d6abc", "0d6", "2d0", "abc", ""]:
            with self.subTest(cmd=cmd):
                with self.assertRaises(ValueError):
                    rollem(cmd)

    def test_roll_dice_rejects_boolean_values(self):
        with self.assertRaises(ValueError):
            roll_dice(True, 1)

        with self.assertRaises(ValueError):
            roll_dice(6, False)


if __name__ == "__main__":
    unittest.main()
