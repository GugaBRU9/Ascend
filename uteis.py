import random
import re


DICE_COMMAND_PATTERN = re.compile(r"^(\d+)(#?)d(\d+)$")


def roll_dice(dice, num, sum_all=False):
    if type(dice) is not int or dice <= 0:
        raise ValueError("dice deve ser um inteiro maior que zero")

    if type(num) is not int or num <= 0:
        raise ValueError("num deve ser um inteiro maior que zero")

    rolls = [random.randint(1, dice) for _ in range(num)]

    if sum_all:
        return [sum(rolls), rolls]

    return [max(rolls), rolls]


def rollem(cmd: str):
    if not isinstance(cmd, str):
        raise ValueError("cmd deve ser um texto no formato NdM ou N#dM")

    match = DICE_COMMAND_PATTERN.match(cmd.strip())
    if not match:
        raise ValueError("comando de dado invalido. Use NdM ou N#dM")

    num = int(match.group(1))
    sum_all = match.group(2) == "#"
    dice = int(match.group(3))

    return roll_dice(dice, num, sum_all)
