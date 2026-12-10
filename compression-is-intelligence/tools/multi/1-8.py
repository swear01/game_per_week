import random
CFG = [(1, 20, 9*3600+12*60+3), (2, 12, 3*3600+5*60+9), (3, 16, 14*3600+59*60+40), (4, 10, 21*3600+1)]
def gen(N, seed, t):
    r = random.Random(seed); txt = ''; fields = []
    clock = lambda: '2026-03-14 %02d:%02d:%02d' % (t//3600, t//60%60, t%60)
    for k in range(1, N+1):
        name = 'pkg-%02d' % k; size = r.randint(300, 9999)
        txt += f'{clock()} INFO  start {name} ({size} KB)\n'
        fail = r.randint(2, 9) if r.random() < 0.25 else 0
        fields.append((size, fail)); ds = []
        p = 1
        while p <= 10:
            d = r.randint(0, 3); t += d; ds.append(d)
            txt += f'{clock()} INFO  {name} [{"#"*p}{"-"*(10-p)}] {p*10:3d}%\n'
            if p == fail:
                d = r.randint(0, 3); t += d; ds.append(d)
                txt += f'{clock()} WARN  retry {name}\n'; fail = 0; p = 0
            p += 1
        txt += f'{clock()} INFO  done {name}\n'
        g = r.randint(0, 63); t += 5 + g; ds.append(g)
        fields[-1] = fields[-1] + (ds,)
    return txt, fields
def params(): return [(c[2], c[1], gen(c[1], c[0], c[2])[1]) for c in CFG]
def cases(): return [gen(c[1], c[0], c[2])[0] for c in CFG]
SYM = sorted(set(''.join(cases())))
