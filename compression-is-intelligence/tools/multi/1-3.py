SYM = list('0123456789 ')
RANGES = [(2, 4000), (10000, 10700), (100000, 100500), (1000000, 1000300)]
def cases():
    out = []
    for lo, hi in RANGES:
        ps = [n for n in range(lo, hi) if n > 1 and all(n % d for d in range(2, int(n ** .5) + 1))]
        out.append(' '.join(map(str, ps)))
    return out
