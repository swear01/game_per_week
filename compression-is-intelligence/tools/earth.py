# 1-12「地球的回信」：地球送上來的一筆畫（傅立葉圓圈）。劇情題，不計分，玩家只按執行。
# 這裡畫圖、算係數、寫出地球的 decoder 和 blob；make_levels.py 呼叫 build() 併進 levels.js。
# 用法：python3 -I tools/earth.py 用目前的 engine 跑一遍，確認解得出來並印出大小。
import os, sys, json, math, cmath

N = 512          # 輸出幾個點（也是 cos 表的大小，角度用 0..N-1 表示）
K = 48           # 正反各 K 個頻率，共 2K 個圓
S = 1 << 20      # 定點數的 1
RICE = 3
SYM = [chr(0x4E00 + i) for i in range(1024)]   # 座標 0..1023，一個座標一個符號


# ---- 畫：發射台上的火箭，看台上一家三口揮手。一筆、封閉 ----
def _ring(cx, cy, r, a0, a1, n=16):
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]

def _person(cx, base, h):   # 從左腳走一圈到左腳：左手垂著，右手舉起來揮
    s = h / 300
    P = lambda *q: [(cx + x * s, base + y * s) for x, y in q]
    return (P((-55, 0), (-48, -90), (-62, -175), (-110, -95), (-135, -105), (-90, -190), (-23, -195))
            + _ring(cx, base - 245 * s, 55 * s, 115, 425)
            + P((23, -195), (70, -190), (115, -260), (105, -310), (130, -345), (150, -335), (165, -345), (160, -300), (145, -250), (85, -150), (62, -165),
                (48, -90), (55, 0), (22, 0), (0, -75), (-22, 0), (-55, 0)))

def drawing():
    rocket = [(40, 800), (95, 800), (95, 690), (130, 640), (130, 330), (155, 260), (190, 200), (225, 260), (250, 330), (250, 640), (285, 690), (285, 800),
              (235, 800), (215, 740), (165, 740), (145, 800), (95, 800)]
    return (rocket + [(300, 800), (300, 660)]
            + _person(440, 660, 290) + _person(635, 660, 230) + _person(850, 660, 290)
            + [(1012, 660), (1012, 730), (300, 730), (300, 800), (40, 800)])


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
            'draw': {'o': o, 'k': circles, 'zh': '一筆畫：火箭旁邊，一家三口站在看台上揮手',
                     'en': 'A one-line drawing: a family of three waving from the stands beside a rocket'},
            'dec': DECODER, 'blob': '\n'.join(''.join(map(str, bits[i:i + 64])) for i in range(0, len(bits), 64)),
            'outro': '地球回信：我們在看。', 'outroEn': 'From Earth: we are watching.'}


if __name__ == '__main__':
    L = build()
    from engine import judge
    r = json.loads(judge(json.dumps(L), encoder(L['blob']), L['dec']))
    assert r['ok'], r.get('error')
    pts = [ord(c) - 0x4E00 for c in L['data']]
    off = [math.dist((pts[2 * t], pts[2 * t + 1]), (v.real, v.imag)) for t, v in enumerate(_resample(drawing(), N))]
    assert len(pts) == 2 * N and sum(off) / N < 12 and max(off) < 40, (sum(off) / N, max(off))   # 畫出來的線要貼著原圖
    print(f"program {r['program']} + pack {r['pack']} = {r['program'] + r['pack']} bits（原始座標 {len(pts) * 10}）  steps {r['steps']}  平均偏差 {sum(off) / N:.1f}  最大 {max(off):.0f}")
