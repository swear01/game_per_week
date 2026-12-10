import random, json
SYM = ['\n',' ','#','%','(',')','-','0','1','2','3','4','5','6','7','8','9',':','A','B','F','I','K','N','O','R','W','[',']','a','d','e','g','k','n','o','p','r','s','t','y']
# (month, day, start seconds, packages, retry chance, max size KB, seed)
PARAMS = [(3, 15, 33123, 6, 0.4, 1500, 1), (11, 2, 7 * 3600 + 905, 7, 0.3, 9000, 2),
          (7, 28, 16 * 3600 + 2411, 5, 0.6, 400, 3), (12, 9, 11 * 3600 + 1999, 6, 0.2, 16000, 4)]
def p2(x): return '%02d' % x
def events():
    """per case: dict(M,D,t0,pkgs=[dict(S,f,lines=[(jump,kind)],gap)]) kind: 'p' progress,'r' retry"""
    out = []
    for M, D, t0, n, rp, mx, seed in PARAMS:
        r = random.Random(seed); pk = []
        for _ in range(n):
            S = r.randint(20, mx); f = r.randint(1, 9) if r.random() < rp else 0
            jumps = []
            q, w, f2 = 1, 0, f
            lines = []
            while q < 11:
                j = r.randint(1, 32) if r.random() < 0.18 else 0
                if w: lines.append((j, 'r')); w = 0; q = 1
                else:
                    lines.append((j, 'p', q))
                    if q == f2: w = 1; f2 = 0
                    else: q += 1
            pk.append(dict(S=S, f=f, lines=lines, gap=r.randint(0, 200)))
        out.append(dict(M=M, D=D, t0=t0, pkgs=pk))
    return out
def render(c):
    t = c['t0']; res = []; k = 0
    def L(s):
        res.append('2026-%s-%s %s:%s:%s %s' % (p2(c['M']), p2(c['D']), p2(t // 3600), p2(t // 60 % 60), p2(t % 60), s))
    for i, pk in enumerate(c['pkgs']):
        k = i + 1; P = 'pkg-' + p2(k)
        L('INFO  start %s (%d KB)' % (P, pk['S']))
        for ln in pk['lines']:
            t += ln[0]
            if ln[1] == 'r': L('WARN  retry ' + P)
            else:
                q = ln[2]; L('INFO  %s [%s%s] %s%d%%' % (P, '#' * q, '-' * (10 - q), ' ' if q < 10 else '', q * 10))
        L('INFO  done ' + P)
        t += 5 + pk['gap']
    return '\n'.join(res) + '\n'
def cases(): return [render(c) for c in events()]
