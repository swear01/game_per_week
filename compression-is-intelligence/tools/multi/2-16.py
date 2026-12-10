import sys
import os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from prose import ROMAJI
_P = ROMAJI.split('\n\n')
# 三位筆友的來信（每封兩到三段）。
SYM = sorted(set(ROMAJI))
def cases(): return ['\n\n'.join(_P[a:b]) for a, b in ((0, 3), (3, 6), (6, 9))]
