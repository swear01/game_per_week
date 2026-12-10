import random
# 巡天紀錄：望遠鏡每找到一顆小行星記一行：時間、方位（星座，黃道附近的 16 個）、亮度（星等）、大小（公尺）、ID
SKY = ['Aquarius', 'Aries', 'Cancer', 'Capricornus', 'Cetus', 'Gemini', 'Leo', 'Libra', 'Ophiuchus', 'Orion', 'Pisces', 'Sagittarius', 'Scorpius', 'Sextans', 'Taurus', 'Virgo']
# (xorshift32 seed, start hour, sightings, rng seed, mean gap seconds)
CFG = [(2463534242, 20, 60, 5, 12), (123456789, 3, 50, 6, 20), (362436069, 12, 50, 7, 8), (88172645, 8, 40, 8, 30)]
def gen(seed, hour, n, rs, mean):
    r = random.Random(rs); x = seed; t = hour * 3600; rows = []
    def nxt():
        nonlocal x
        x ^= (x << 13) & 0xffffffff; x ^= x >> 17; x ^= (x << 5) & 0xffffffff; return x
    txt = f'{hour:02d}:00:00 telescope on, id generator xorshift32\n'
    for _ in range(n):
        d = min(63, int(r.expovariate(1 / mean))); t += d; a = r.randrange(16); b = r.randrange(16); num = 10 + r.randrange(90)
        h = ''.join('%08x' % nxt() for _ in range(4)); h = h[:12] + '4' + h[13:16] + '89ab'[int(h[16], 16) & 3] + h[17:]
        rows.append((d, a, b, num, h))
        txt += f'{t//3600:02d}:{t//60%60:02d}:{t%60:02d} {SKY[a]:<13s}mag {12 + b}  {num} m  id {h[:8]}-{h[8:12]}-{h[12:16]}-{h[16:20]}-{h[20:]}\n'
    return txt, rows
def params(): return [(c[0], c[1], gen(*c)[1]) for c in CFG]
def cases(): return [gen(*c)[0] for c in CFG]
SYM = sorted(set(''.join(cases())))
