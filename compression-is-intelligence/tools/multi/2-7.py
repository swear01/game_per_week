import random
SYM = ['.', 'E']
def cases():
    out = []
    for seed, rate in ((61, 0.02), (62, 0.012), (63, 0.03), (64, 0.02)):
        r = random.Random(seed)
        s = ''.join('E' if r.random() < rate else '.' for _ in range(21599)) + 'E'
        out.append(s)
    return out
