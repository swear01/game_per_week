# 用目前的 原型/engine.py 重判 stars/ 下每一題的三份作者解，和 stars/ch*.json 記的大小比對。只讀不寫。
# 用法：python3 -I tools/verify.py [ch1 ch2a ch2b]
import sys, os, re, json
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(ROOT, '原型')); from engine import judge, LIBCOST

js = open(os.path.join(ROOT, '原型', 'levels.js'), encoding='utf-8').read()
js = re.sub(r"^  '(\d)':", r'  "\1":', js[js.index('{'):js.rindex('}') + 1], flags=re.M).replace('],\n}', ']\n}')
LV = {L['id']: L for ch in json.loads(js).values() for L in ch}

def solve(level, sol):   # 作者解的 pack 是 0/1 文字時，包成 encoder 交給 judge；多筆時一行一份，第一行共用
    if sol.get('encoder', '').strip(): return json.loads(judge(json.dumps(level), sol['encoder'], sol['decoder'], '', 'en'))
    text = sol.get('blob', ''); lines = text.split('\n') if 'cases' in level else [text]
    bits = sol.get('bits'); bits = all(set(''.join(x.split())) <= {'0', '1'} for x in lines) if bits is None else bits
    if bits:
        v = [[int(c) for c in ''.join(x.split())] for x in lines] if 'cases' in level else [int(c) for c in ''.join(lines[0].split())]
        return json.loads(judge(json.dumps(level), 'pack = ' + repr(v), sol['decoder'], '', 'en'))
    return json.loads(judge(json.dumps(level), '', sol['decoder'], text, 'en'))

GZIP_STAR1 = {'1-10'}   # 真亂數：一星是 gzip 壓完的大小
bad = 0
for fn in sys.argv[1:] or ['ch1', 'ch2a', 'ch2b']:
    want = json.load(open(os.path.join(HERE, 'stars', fn + '.json'))); want.pop('limit', None)
    for k, w in want.items():
        L = LV[k]; level = {'sym': L['sym'], 'limit': L.get('limit', 5_000_000), **({'cases': L['cases']} if 'cases' in L else {'data': L['data']})}
        got = []
        for n in (1, 2, 3):
            r = solve(level, json.load(open(os.path.join(HERE, 'stars', k, f'{n}.json'))))
            got.append(r['program'] + r['pack'] if r['ok'] else None)
            if not r['ok']: print('  FAIL', k, n, r.get('error'))
        if k in GZIP_STAR1: got[0] = L['gzip']   # 這題的一星門檻刻意用 gzip 大小，不是作者解
        ok = got == w == L['stars'] and got[0] > got[1] > got[2]
        bad += not ok; print(k, got, 'OK' if ok else f'MISMATCH ch={w} levels.js={L["stars"]}')
# 說明頁（guide.js）裡寫死的函式庫價錢要和 engine 算出來的一樣
G = open(os.path.join(ROOT, '原型', 'guide.js'), encoding='utf-8').read()
for sec in re.split(r"\bid:'", G)[1:]:
    k = sec.split("'")[0].removeprefix('lib-')
    for n in re.findall(r'<b>(\d+) bits</b>', sec):
        if k in LIBCOST and int(n) != LIBCOST[k]: bad += 1; print(f'guide.js {k}: {n} bits, engine {LIBCOST[k]}')
print('all ok' if not bad else f'{bad} problem(s)'); sys.exit(bool(bad))
