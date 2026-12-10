import random
SYM = ['\n'] + list('0123456789')
SIZES = [140, 120, 100, 80, 60]   # 五個區，每一列是一塊天區裡數到的小行星數
def _nums():
    out = []
    for k, n in enumerate(SIZES):
        r = random.Random(2400 + k)
        out.append([int(10 ** r.uniform(2, 5)) for _ in range(n)])
    return out
NUMS = _nums()
def cases(): return ['\n'.join(map(str, v)) for v in NUMS]
