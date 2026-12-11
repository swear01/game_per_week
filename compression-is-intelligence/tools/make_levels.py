import sys, os, io, json, zlib, random, math, datetime, base64, heapq, contextlib
SP = os.path.dirname(os.path.abspath(__file__))   # tools/
sys.path.insert(0, SP)
from prose import HUFFMAN, LZ_V1, LZ_EDITS, GZIP, ROMAJI
W = os.path.dirname(SP)   # 專案根目錄
OUT = W + '/原型/levels.js'

def gz(s): return len(zlib.compress(s.encode('utf-8'), 9)) * 8
def src_slice(fn, start, end, pre='import random, math, datetime\n'):
    t = open(f'{SP}/{fn}').read(); a = t.index(start); b = t.index(end)
    ns = {}; exec(pre + t[a:b], ns); return ns

ledger_ns = src_slice('ledger.py', 'r=random.Random(4)', '# ---- encoder', 'import random, math, datetime\n')
signup_ns = src_slice('signup.py', 'SPECIES=', "PROG='''")
logbar_ns = src_slice('logbar.py', 'def gen', "PROG='''")
LEDGER = ledger_ns['make'](100)[0]

def lv(id, name, sym, data=None, cases=None, stars=None, challenge=False, limit=None):
    L = {'id': id, 'name': name, 'sym': sym}
    if limit: L['limit'] = limit   # decode 合計步數上限，預設 5,000,000
    if cases is None:
        L['data'] = data; txt = [data]
    else:
        L['cases'] = cases; L['shared'] = True; txt = cases
    g = sum(gz(t) for t in txt)
    L['stars'] = stars or [g, None, None]; L['gzip'] = g; L['challenge'] = challenge
    return L
def sorted_sym(*texts): return sorted(set(''.join(texts)))
def text_lv(id, name, data, stars=None, challenge=False):
    return lv(id, name, sorted_sym(data), data=data, stars=stars, challenge=challenge)

# ---------- fonts ----------
F = {
 'R': ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
 'U': ["#...#"] * 6 + [".###."],
 'N': ["#...#", "##..#", "##..#", "#.#.#", "#..##", "#..##", "#...#"],
 'L': ["#...."] * 6 + ["#####"],
 'E': ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
 'G': [".###.", "#...#", "#....", "#.###", "#...#", "#...#", ".###."],
 'T': ["#####"] + ["..#.."] * 6,
 'H': ["#...#"] * 3 + ["#####"] + ["#...#"] * 3,
}
def render(word, sx, sy, slant=0, pad=2):
    # slant: columns shifted per `slant` pixel rows (0 = none); returns list of rows
    cols = []
    rows_px = 7
    cells = []  # per glyph column list
    line = [''] * rows_px
    for ch in word:
        if ch == ' ':
            for r in range(rows_px): line[r] += '.' * 3
        else:
            for r in range(rows_px): line[r] += F[ch][r].replace('#', '#') + '.'
    H = rows_px * sy
    shift_total = (H - 1) // slant if slant else 0
    width = len(line[0]) * sx + shift_total + 2 * pad
    out = []
    for y in range(H):
        row = ''.join(c * sx for c in line[y // sy])
        off = pad + (shift_total - y // slant if slant else 0)
        out.append(' ' * off + row.replace('.', ' ') + ' ' * (width - off - len(row)))
    return out

LV1, LV2 = [], []
# ================= Chapter 1 =================
LV1.append(lv('1-1', '一切正常', list('ABCDEFGHIJKLMNOPQRSTUVWXYZ'), data='A' * 937, stars=[136, 90, 63]))
LV1.append(lv('1-2', '轉一圈看到的星星', list('ABCDEFGHIJKLMNOPQRSTUVWXYZ'), data='QWERTYUIOPASD' * 40, stars=[208, 160, 128]))
pr = [n for n in range(2, 10001) if all(n % d for d in range(2, int(n ** .5) + 1))]
LV1.append(lv('1-3', '校準訊號', list('0123456789') + [' '], data=' '.join(map(str, pr)), stars=[2000, 600, 413]))
LV1.append(text_lv('1-4', '月底記帳', LEDGER, stars=[gz(LEDGER), None, 4043]))
# spiral
n = 16; M = [[0] * n for _ in range(n)]; x = y = 0; dx, dy = 1, 0
for k in range(1, n * n + 1):
    M[y][x] = k
    nx, ny = x + dx, y + dy
    if not (0 <= nx < n and 0 <= ny < n and M[ny][nx] == 0): dx, dy = -dy, dx; nx, ny = x + dx, y + dy
    x, y = nx, ny
SPIRAL = ''.join(''.join('%4d' % v for v in row) + '\n' for row in M)
LV1.append(text_lv('1-5', '小行星的探勘路線', SPIRAL))
# life
def lframes(cells, Wd, Ht, G):
    live = set(cells); o = []
    for g in range(G):
        for y in range(Ht): o.append(''.join('#' if (x, y) in live else '.' for x in range(Wd)) + '\n')
        o.append('\n'); nb = {}
        for (x, y) in live:
            for ddx in (-1, 0, 1):
                for ddy in (-1, 0, 1):
                    if ddx or ddy:
                        p = (x + ddx, y + ddy)
                        if 0 <= p[0] < Wd and 0 <= p[1] < Ht: nb[p] = nb.get(p, 0) + 1
        live = {p for p, c in nb.items() if c == 3 or (c == 2 and p in live)}
    return ''.join(o)
def lpat(rows, ox, oy): return [(ox + x, oy + y) for y, r in enumerate(rows) for x, ch in enumerate(r) if ch == '#']
P = [([ '.##', '##.', '.#.'], 24, 24, 40, None), (['......#.', '##......', '.#...###'], 20, 14, 131, None),
     (['.#.', '..#', '###'], 12, 12, 30, None), (['.#.....', '...#...', '##..###'], 32, 24, 40, None),
     (['..###...###..', '.............', '#....#.#....#', '#....#.#....#', '#....#.#....#', '..###...###..', '.............',
       '..###...###..', '#....#.#....#', '#....#.#....#', '#....#.#....#', '.............', '..###...###..'], 15, 15, 30, None),
     (['.#..#', '#....', '#...#', '####.'], 30, 10, 40, 22)]
LIFE = [lframes(lpat(r, ox if ox is not None else (Wd - len(r[0])) // 2, (Ht - len(r)) // 2), Wd, Ht, G) for r, Wd, Ht, G, ox in P]
LV1.append(lv('1-6', '培養皿觀察簿', ['.', '#', '\n'], cases=LIFE, stars=[sum(gz(c) for c in LIFE), None, 2156], limit=15_000_000))
SIGNUP = signup_ns['gen'](200)[0]
LV1.append(text_lv('1-7', '巡天紀錄', SIGNUP))
LOGBAR = logbar_ns['gen'](20)[0]
LV1.append(text_lv('1-8', '等不完的下載', LOGBAR, stars=[gz(LOGBAR), None, 2916]))
# pi
def pi_digits(nd):
    scale = 10 ** (nd + 10)
    def arctan_inv(x):
        t = s = scale // x; x2 = x * x; k = 3; sign = -1
        while t:
            t //= x2; s += sign * (t // k); k += 2; sign = -sign
        return s
    return str(4 * (4 * arctan_inv(5) - arctan_inv(239)))[:nd]
PI = pi_digits(1000); PI = PI[0] + '.' + PI[1:]
assert PI.startswith('3.14159265358979') and PI.endswith('216420198')
MONKEY = open(f'{SP}/monkey.txt').read()   # secrets 產生一次後固定；沒有任何規則可找
LV1.append(lv('1-10', '來路不明的訊號', list("abcdefghijklmnopqrstuvwxyz .,'!?"), data=MONKEY,
              stars=[gz(MONKEY), 6170, 6016], limit=200_000))   # 一星 = gzip（比原檔還大）；三星 = 原封不動
LV1.append(lv('1-11', '生日快樂', ['\n'], data='\n'))   # 資料在 multi/1-11.py
LV1.append(lv('1-9', '背誦大賽逐字稿', list('0123456789.'), data=PI, stars=[3600, 1500, 927], challenge=True))

# ================= Chapter 2 =================
r = random.Random(11)
CASES = []
for _ in range(10):
    ls = sorted(r.sample('ABCDEFGHIJKLMNOPQRSTUVWXYZ', 8)); CASES.append(''.join(r.choice(ls) for _ in range(r.randint(300, 1500))))
LV2.append(lv('2-1', '十個頻道的雜訊', list('ABCDEFGHIJKLMNOPQRSTUVWXYZ'), cases=CASES))
B64 = base64.b64encode(LEDGER.encode()).decode()
g64 = gz(B64)
LV2.append(text_lv('2-2', '郵件附件', B64, stars=[g64, gz(LEDGER), 4043]))
BAN = render('RUN LENGTH', 3, 2, slant=0, pad=3)
BANNER = '\n'.join(['' + ' ' * 0 + ' ' * len(BAN[0])] * 2 + BAN + [' ' * len(BAN[0])] * 2) + '\n'
LV2.append(text_lv('2-3', '家鄉的招牌', BANNER))
r = random.Random(23)
BENF = '\n'.join(str(int(10 ** r.uniform(2, 5))) for _ in range(500))
LV2.append(text_lv('2-4', '各區的小行星數量', BENF))
LV2.append(text_lv('2-5', '每日回報', HUFFMAN))
ZH = open(W + '/第5題中文草稿.txt', encoding='utf-8').read().strip()
LV2.append(text_lv('2-6', '寫給學校的專欄', ZH))
r = random.Random(61)
SRV = ''.join('E' if r.random() < 0.02 else '.' for _ in range(86400))
LV2.append(text_lv('2-7', '小行星上的地震儀', SRV))
r = random.Random(71)
def gam():
    k = 0
    while r.random() < 0.5 and k < 14: k += 1
    return r.randrange(2 ** k, 2 ** (k + 1))
DW = ['\n'.join(str(gam()) for _ in range(m)) for m in (180, 260, 320, 220, 400)]
LV2.append(lv('2-8', '小行星在視野裡停留了幾秒', sorted_sym(*DW), cases=DW))
TERMS = """abacus,abstract,address,almanac,antenna,archive,ardour,arrow,atlas,audit,backlog,ballast,beacon,binder,bit,block,bobbin,bookmark,bridge,buffer,bulletin,cabinet,cable,cache,cadence,canvas,carbon,cartridge,catalogue,channel,chapter,checksum,cipher,circuit,clerk,clock,code,codebook,column,compass,counter,courier,cursor,dial,diary,dictionary,digit,dispatch,docket,drawer,dynamo,echo,edition,envelope,errata,exchange,fax,ferry,filament,filing,folio,footnote,frequency,fuse,gauge,gazette,glossary,graph,grid,harbour,header,hinge,index,ink,junction,keyboard,ledger,lever,lexicon,library,lighthouse,line,lookup,magnet,manifest,margin,memo,meter,microfilm,node,notation,octave,office,packet,page,parcel,pointer,postmark,pulse,quill,queue,receipt,register,relay,ribbon,roster,schedule,signal,spool,stamp,switchboard,tape,telegram,terminal,timetable,transcript,transmitter,tube,wire""".split(',')
r = random.Random(81); IDX = []
for t in sorted(TERMS):
    k = r.choice([2, 2, 3, 3, 4, 5, 6, 8, 10]); p = r.randint(1, 60); pg = [p]
    while len(pg) < k:
        p += 1 + int(r.expovariate(1 / 30))
        if p > 480: break
        pg.append(p)
    IDX.append(t.capitalize() + ' ' + ', '.join(map(str, pg)))
LV2.append(text_lv('2-9', '小行星的照片索引', '\n'.join(IDX)))
# download log with real-ish distribution
def gen2(N, seed=3):
    r = random.Random(seed); t = 9 * 3600 + 12 * 60 + 3; o = []
    clk = lambda: '2026-03-15 %02d:%02d:%02d' % (t // 3600 % 24, t // 60 % 60, t % 60)
    for k in range(1, N + 1):
        name = 'pkg-%02d' % k; size = int(10 ** r.uniform(1.3, 4))
        o.append(f'{clk()} INFO  start {name} ({size} KB)')
        fail = r.randint(2, 9) if r.random() < .25 else 0; p = 1
        while p <= 10:
            t += 0 if r.random() < .85 else 1 + int(r.expovariate(1 / 6))
            o.append(f'{clk()} INFO  {name} [{"#" * p}{"-" * (10 - p)}] {p * 10:3d}%')
            if p == fail:
                t += 0 if r.random() < .85 else 1 + int(r.expovariate(1 / 6))
                o.append(f'{clk()} WARN  retry {name}'); fail = 0; p = 0
            p += 1
        o.append(f'{clk()} INFO  done {name}'); t += 5 + int(r.expovariate(1 / 40))
    return '\n'.join(o) + '\n'
LOG2 = gen2(25)
LV2.append(text_lv('2-10', '第二天的下載', LOG2))
LZ_V2 = LZ_V1
for a, b in LZ_EDITS:
    assert a in LZ_V2, a; LZ_V2 = LZ_V2.replace(a, b)
LV2.append(text_lv('2-11', '第七課講義', LZ_V1 + '\n\n' + LZ_V2))
r = random.Random(101)
st = dict(turn=1, hp=100, gold=40, x=8, y=9, items=['sword']); V = []
ITEMS = ['potion', 'key', 'map', 'shield', 'lamp', 'rope', 'torch']
for i in range(120):
    if i:
        st = json.loads(json.dumps(st)); st['turn'] += 1
        ax = r.choice('xy'); st[ax] += r.choice([-1, 1])
        if r.random() < .12: st['hp'] = max(1, st['hp'] - r.randint(3, 15))
        if r.random() < .15: st['gold'] += r.randint(5, 30)
        if r.random() < .06 and len(st['items']) < 7: st['items'].append(ITEMS[len(st['items']) - 1])
    V.append(json.dumps(st, indent=2))
LV2.append(text_lv('2-12', '勇者的自動存檔', '\n'.join(V) + '\n'))
LV2.append(text_lv('2-13', '寄給船長的信', GZIP))
r = random.Random(131)
LV2.append(text_lv('2-14', '感測器自我檢查', ''.join('F' if r.random() < .05 else 'P' for _ in range(8000))))
r = random.Random(141)
SEG = [(0, 7, [.80, .15, .04, .01]), (7, 12, [.05, .15, .40, .40]), (12, 19, [.02, .08, .20, .70]), (19, 24, [.45, .35, .15, .05])]
TR = ''
for a, b, w in SEG: TR += ''.join(r.choices('.-+#', weights=w)[0] for _ in range((b - a) * 360))
LV2.append(text_lv('2-15', '通訊線路的一天', TR))
LV2.append(text_lv('2-16', '日本筆友的信', ROMAJI))
# challenge A
LV2.append(lv('2-17', '同一段雜訊，收到十次', list('ABCDEFGHIJKLMNOPQRSTUVWXYZ'), data='A', challenge=True))   # 資料在 multi/2-17.py
# words.txt：macOS /usr/share/dict/words 的小寫單字，存一份才不受機器影響
ws = [x for x in open(f'{SP}/words.txt').read().split('\n') if x.isalpha() and x.islower()]
WORDS = '\n'.join(ws[::40][:2000])
LV2.append(text_lv('2-18', '用過的字', WORDS, challenge=True))
ITAL = render('LETTER', 1, 2, slant=2, pad=1)
ITALIC = '\n'.join(ITAL) + '\n'
LV2.append(text_lv('2-19', '斜斜的霓虹燈', ITALIC, challenge=True))
MIX = BANNER + '\n'.join(BENF.split('\n')[:120]) + '\n' + '\n\n'.join(HUFFMAN.split('\n\n')[:3]) + '\n' + '\n'.join(IDX[:30]) + '\n' + SRV[:1200] + '\n'
LV2.append(text_lv('2-20', '船長的資料夾', MIX, challenge=True))
# challenge E: Unix pack style
def pack(text):
    b = text.encode(); cnt = {}
    for c in b: cnt[c] = cnt.get(c, 0) + 1
    h = [(f, c, c) for c, f in sorted(cnt.items())]; heapq.heapify(h)
    depth = {c: 0 for c in cnt}; tie = 256; mem = {}
    items = [(f, c, [c]) for f, c, _ in h]; heapq.heapify(items)
    while len(items) > 1:
        a = heapq.heappop(items); bb = heapq.heappop(items)
        for c in a[2] + bb[2]: depth[c] += 1
        heapq.heappush(items, (a[0] + bb[0], tie, a[2] + bb[2])); tie += 1
    assert len(cnt) > 1 and max(depth.values()) < 32
    order = sorted(cnt, key=lambda c: (depth[c], c)); code = 0; prevl = depth[order[0]]; codes = {}
    for i, c in enumerate(order):
        if i: code = (code + 1) << (depth[c] - prevl)
        prevl = depth[c]; codes[c] = format(code, f'0{prevl}b')
    bits = format(len(cnt), '08b') + ''.join(format(c, '08b') + format(depth[c], '05b') for c in order) + ''.join(codes[c] for c in b)
    return bits, len(cnt), max(depth.values())
PK, nd, ml = pack(LEDGER)
packgz = len(zlib.compress(int(PK.ljust((len(PK)+7)//8*8,'0'),2).to_bytes((len(PK)+7)//8,'big'),9))*8
LV2.append(lv('2-21', '船長收著的封包', ['0', '1'], data=PK, stars=[packgz, gz(LEDGER), 4500], challenge=True))

# ================= write =================
# 多筆版本：multi/<id>.py 有 cases() 和 SYM 的話，換掉原本那一筆
import importlib.util
for L in LV1 + LV2:
    f = f'{SP}/multi/{L["id"]}.py'
    if not os.path.exists(f): continue
    spec = importlib.util.spec_from_file_location('m' + L['id'].replace('-', '_'), f); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
    L.pop('data', None); L['cases'] = m.cases(); L['sym'] = list(m.SYM); L['shared'] = True
    L['gzip'] = sum(gz(t) for t in L['cases'])

# 實測的星數與步數上限（stars/ch*.json，每題三份作者解量出來的）蓋過上面的暫定值
LIMIT_FIX = {'1-6': 20_000_000}   # 二星的笨模擬要 1,270 萬步，留點空間
for fn in ('ch1', 'ch2a', 'ch2b'):
    if not os.path.exists(f'{SP}/stars/{fn}.json'): continue
    S = json.load(open(f'{SP}/stars/{fn}.json')); lim = S.pop('limit', {})
    if os.path.exists(f'{SP}/stars/{fn}_limits.json'): lim = {**json.load(open(f'{SP}/stars/{fn}_limits.json')), **lim}
    for L in LV1 + LV2:
        if L['id'] in S: L['stars'] = S[L['id']]
        if L['id'] in lim: L['limit'] = LIMIT_FIX.get(L['id'], lim[L['id']])
from earth import build as earth_build
LV1.append(earth_build())   # 1-12：劇情題，不計分
LV1[-1]['gzip'] = gz(LV1[-1]['data'])
# 資料的指紋：資料換了，舊的最佳成績就不算數（index.html 比對 ver）
import hashlib
for L in LV1 + LV2: L['ver'] = hashlib.sha1(json.dumps([L['sym'], L.get('data'), L.get('cases')], ensure_ascii=False).encode()).hexdigest()[:8]
def dump(L): return '    ' + json.dumps(L, ensure_ascii=False, separators=(',', ':'))
for lst in (LV1, LV2):
    for L in lst:
        for t in ([L['data']] if 'data' in L else L['cases']):
            assert set(t) <= set(L['sym']), (L['id'], set(t) - set(L['sym']))
from ch0 import build as ch0_build
LV0 = ch0_build()   # 第零章：只教寫程式，不計分（free）
for L in LV0: L['ver'] = hashlib.sha1(json.dumps([L['sym'], L['data']], ensure_ascii=False).encode()).hexdigest()[:8]
js = '// generated by make_levels.py — do not edit by hand\nconst LEVELS = {\n'
for k, lst in (('0', LV0), ('1', LV1), ('2', LV2)):
    js += f"  '{k}': [\n" + ',\n'.join(dump(L) for L in lst) + '\n  ],\n'
js += '};\n'
open(OUT, 'w', encoding='utf-8').write(js)
if __name__ == '__main__':
    print(f'pack: {nd} distinct bytes, max code len {ml}, bits {len(PK)}; base64 gzip {g64}')
    for lst in (LV1, LV2):
        for L in lst:
            ts = [L['data']] if 'data' in L else L['cases']
            print(f"{L['id']:5s} {L['name']:8s} chars={sum(map(len,ts)):7d} syms={len(L['sym']):3d} gzip={L['gzip']:7d} stars={L['stars']}")
    print(os.path.getsize(OUT), 'bytes')
