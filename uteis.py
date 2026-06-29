import random
import re

def roll_dice(dice, num, all=False):
    rolls = []
    for _ in range(num):
        rolls.append(random.randint(1, dice))
    if all:
        return [sum(rolls), rolls]
    return [max(rolls), rolls]

def rollem(cmd : str):
    match = re.match(r'(\d+)(#?)d(\d+)', cmd)
    if match:
        num = int(match.group(1))
        all = match.group(2) == '#'
        dice = int(match.group(3))
        return roll_dice(dice, num, all)
    
