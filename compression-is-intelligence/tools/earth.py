# 1-12「地球的回信」：地球送上來的一筆畫（傅立葉圓圈）。劇情題，不計分，玩家只按執行。
# 這裡畫圖、算係數、寫出地球的 decoder 和 blob；make_levels.py 呼叫 build() 併進 levels.js。
# 用法：python3 -I tools/earth.py 用目前的 engine 跑一遍，確認解得出來並印出大小。
import os, sys, json, math, cmath

N = 512          # 輸出幾個點（也是 cos 表的大小，角度用 0..N-1 表示）
K = 96           # 正反各 K 個頻率，共 2K 個圓
S = 1 << 20      # 定點數的 1
RICE = 3
SYM = [chr(0x4E00 + i) for i in range(1024)]   # 座標 0..1023，一個座標一個符號


# ---- 畫：小美畫的。背影：媽媽抱著阿哲、牽著小美，看著天上一道煙拉到一個小點。一筆、封閉 ----
# 從天上的小點起筆，最後一筆沿著煙爬回小點收尾：那個點就是船。
def _ring(cx, cy, r, a0, a1, n=16):
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]

def _limb(a, b, w, hand):   # 手或腳：從 a 伸到 b，粗 w，末端一個圓（手掌、腳掌）；順時針繞一圈回到 a 的另一側
    (ax, ay), (bx, by) = a, b
    d = math.dist(a, b); ux, uy = (bx - ax) / d, (by - ay) / d; nx, ny = uy * w / 2, -ux * w / 2
    t = math.degrees(math.atan2(uy, ux))
    return [(ax + nx, ay + ny)] + _ring(bx, by, hand, t - 140, t + 140, 12) + [(ax - nx, ay - ny)]

def _figure(cx, base, h, left, right, head_r, top):   # 小孩畫的人（背影）：三角形裙子、棒子腳、圓頭。left/right 是兩手的位置（None：沒有那隻手），top 畫頭（從左肩走到右肩）
    s = h / 400
    P = lambda x, y: (cx + x * s, base + y * s)
    arm = lambda x, hand: _limb(P(x, -228), hand, 30 * s, 20 * s) if hand else []
    return ([P(-40, 0), P(-40, -90), P(-110, -90)] + arm(-48, left) + top(P(0, -255 - head_r), head_r * s)
            + arm(48, right) + [P(110, -90), P(40, -90), P(40, 0), P(14, 0), P(14, -90), P(-14, -90), P(-14, 0), P(40, 0)])

def _mei(c, r):   # 小美：大大的圓頭
    return _ring(*c, r, 115, 425, 24)

def _mom(c, r):   # 媽媽：長頭髮披到肩下；右手抱著阿哲，阿哲一隻手指著天上
    x, y = c; zx, zy, zr = x + r * 2.15, y + r * .35, r * .72     # 阿哲的頭
    return ([(x - r * 1.1, y + r * 1.5), (x - r * 1.1, y)] + _ring(x, y, r * 1.1, 180, 345, 12) + [(x + r * 1.2, y + r * .9)]
            + _ring(zx, zy, zr, 165, 400, 14)
            + _limb((zx + zr * .75, zy + zr * 1.3), (zx + zr * 2.4, zy - zr * 1.9), zr * .55, zr * .36)
            + [(zx + zr * 1.05, zy + zr * 2.9)]
            + _limb((zx + zr * .5, zy + zr * 2.9), (zx + zr * .8, zy + zr * 4.5), zr * .8, zr * .4)
            + [(zx - zr * .4, zy + zr * 3.0), (x + r * 1.55, y + r * 2.7)])

def _plume(n=24):   # 煙：從發射台往上彎到小點，越高越細；回傳 (右緣由上往下, 左緣由下往上, 尖端)
    P0, P1, P2 = (760, 745), (790, 360), (640, 130)
    B = lambda t: tuple((1 - t) ** 2 * a + 2 * t * (1 - t) * b + t * t * c for a, b, c in zip(P0, P1, P2))
    L, R = [], []
    for i in range(n + 1):
        t = i / n; (x, y), (x1, y1), (x2, y2) = B(t), B(t - .01), B(t + .01)
        d = math.dist((x1, y1), (x2, y2)); nx, ny = -(y2 - y1) / d, (x2 - x1) / d; w = 3 + 26 * (1 - t) ** 1.6
        L.append((x + nx * w, y + ny * w)); R.append((x - nx * w, y - ny * w))
    return L[::-1], R, B(1)

def drawing():
    down, up, tip = _plume()
    mei = _figure(160, 820, 300, (80, 545), (240, 545), 65, _mei)
    mom = _figure(390, 820, 470, (255, 655), None, 45, _mom)
    dot = (tip[0] - 12, tip[1] - 12)
    return ([tip] + down + _ring(825, 765, 42, -125, 0, 6) + _ring(880, 790, 30, -100, 90, 8) + [(980, 820), (980, 852), (40, 852), (40, 820)]
            + mei + mom + [(650, 820)] + _ring(655, 790, 30, 90, 280, 8) + _ring(700, 765, 42, 180, 305, 6) + up
            + _ring(*dot, 17, 45, 405, 16))


def _resample(p, n):
    d = [0]
    for a, b in zip(p, p[1:]): d.append(d[-1] + math.dist(a, b))
    out, j = [], 0
    for i in range(n):
        s = d[-1] * i / n
        while j < len(d) - 2 and (d[j + 1] < s or d[j + 1] == d[j]): j += 1
        f = (s - d[j]) / (d[j + 1] - d[j]); a, b = p[j], p[j + 1]
        out.append(complex(a[0] + f * (b[0] - a[0]), a[1] + f * (b[1] - a[1])))
    return out

def coefficients():
    """回傳 (圓心, [(頻率, 半徑, 起始角度)])，全部是整數；順序 1, -1, 2, -2, ..."""
    z = _resample(drawing(), N)
    c = lambda k: sum(v * cmath.exp(-2j * math.pi * k * t / N) for t, v in enumerate(z)) / N
    o = c(0)
    circles = []
    for k in (s * f for f in range(1, K + 1) for s in (1, -1)):
        v = c(k)
        circles.append((k, round(abs(v)), round(cmath.phase(v) / (2 * math.pi) * N) % N))
    return (round(o.real), round(o.imag)), circles


# ---- 地球寫的 decoder 和 blob ----
DECODER = f'''N = {N}
S = {S}
c = S
s = 0
cos = []
for i in range(N):
    cos.append(c)
    c, s = (c * {round(S * math.cos(2 * math.pi / N))} - s * {round(S * math.sin(2 * math.pi / N))}) // S, (s * {round(S * math.cos(2 * math.pi / N))} + c * {round(S * math.sin(2 * math.pi / N))}) // S
x0 = read(10)
y0 = read(10)
circles = []
for f in range({K}):
    for k in [f + 1, -(f + 1)]:
        circles.append((k, rice({RICE}), read(9)))
data = []
for t in range(N):
    x = x0 * S
    y = y0 * S
    for k, r, a in circles:
        a = (k * t + a) % N
        x += r * cos[a]
        y += r * cos[(a + {3 * N // 4}) % N]
    data.append(x // S)
    data.append(y // S)
'''

def blob(o, circles):
    x0, y0 = o
    num = lambda v, n: [v >> i & 1 for i in range(n - 1, -1, -1)]
    bits = num(x0, 10) + num(y0, 10)
    for _, r, a in circles:
        bits += [1] * (r >> RICE) + [0] + num(r, RICE) + num(a, 9)
    return bits

def encoder(text):   # 和 index.html 一樣：把 blob 的每個 bit 原樣寫進 pack
    return 'pack = [' + ','.join(''.join(text.split())) + ']'

def build():   # 給 make_levels.py：轉成 levels.js 的格式
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), '原型'))
    from engine import run_program
    o, circles = coefficients()
    bits = blob(o, circles)
    out, _ = run_program(DECODER, bits, SYM)   # 題目的 data 就是地球的 decoder 解出來的點
    return {'id': '1-12', 'name': '地球的回信', 'en': 'A Reply from Earth', 'sym': SYM, 'data': ''.join(SYM[i] for i in out),
            'stars': [None, None, None], 'challenge': False, 'free': True,
            'draw': {'o': o, 'k': circles, 'zh': '小美畫的一筆畫：媽媽抱著阿哲、牽著小美，三個人的背影望著天上一道煙，煙的盡頭是一個小點',
                     'en': 'A one-line drawing by Xiaomei: from behind, Mom holds Azhe and Xiaomei\'s hand; they look up at a trail of smoke that ends in a small dot'},
            'dec': DECODER, 'blob': '\n'.join(''.join(map(str, bits[i:i + 64])) for i in range(0, len(bits), 64)),
            'outro': '小美畫的。她說天上那個點是你們。', 'outroEn': 'Xiaomei drew it. She says the dot in the sky is all of you.'}


if __name__ == '__main__':
    L = build()
    from engine import judge
    r = json.loads(judge(json.dumps(L), encoder(L['blob']), L['dec']))
    assert r['ok'], r.get('error')
    pts = [ord(c) - 0x4E00 for c in L['data']]
    off = [math.dist((pts[2 * t], pts[2 * t + 1]), (v.real, v.imag)) for t, v in enumerate(_resample(drawing(), N))]
    assert len(pts) == 2 * N and sum(off) / N < 12 and max(off) < 40, (sum(off) / N, max(off))   # 畫出來的線要貼著原圖
    print(f"program {r['program']} + pack {r['pack']} = {r['program'] + r['pack']} bits（原始座標 {len(pts) * 10}）  steps {r['steps']}  平均偏差 {sum(off) / N:.1f}  最大 {max(off):.0f}")
