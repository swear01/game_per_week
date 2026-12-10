# 比較函式庫各種寫法：價錢（含 read）與在真實資料上的步數
import sys, json, ast, heapq, collections, importlib.util
import os; os.chdir(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, '../原型')
import engine

def install(src):   # 把一份函式庫原始碼換進引擎（p、h 換成底線名，玩家碰不到）
    code = src.replace('p = [0]', '_p = [0]').replace('p[0]', '_p[0]').replace('h = [0, 0]', '_h = [0, 0]').replace('h[', '_h[')
    engine._LIBCODE = compile(ast.fix_missing_locations(engine._LibLines().visit(engine._Instrument().visit(ast.parse(code)))), '<library>', 'exec')

def lens_of(text, sym):   # Huffman 碼長
    f = collections.Counter(sym.index(c) for c in text)
    h = [(n, i, [s]) for i, (s, n) in enumerate(f.items())]; heapq.heapify(h); L = collections.Counter()
    k = len(h)
    while len(h) > 1:
        a, b = heapq.heappop(h), heapq.heappop(h)
        for s in a[2] + b[2]: L[s] += 1
        heapq.heappush(h, (a[0] + b[0], k, a[2] + b[2])); k += 1
    return [L.get(i, 0) for i in range(len(sym))]

def canon(lens):   # 符號 → 碼（短的在前、同長照編號）
    order = sorted((l, i) for i, l in enumerate(lens) if l); code = 0; prev = order[0][0]; out = {}
    for l, i in order:
        code <<= (l - prev); prev = l; out[i] = format(code, f'0{l}b'); code += 1
    return out

def bench(read_src, huff_src):
    install(read_src + huff_src)
    cost = engine.price(read_src, 1)[0], engine.price(read_src + huff_src, 1)[0] - engine.price(read_src, 1)[0]
    res = {}
    for lid in ('2-5', '2-6'):
        spec = importlib.util.spec_from_file_location('m', f'multi/{lid}.py'); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
        sym = list(m.SYM); cases = m.cases(); text = ''.join(cases)
        lens = lens_of(text, sym); C = canon(lens)
        packs = [[int(b) for c in t for b in C[sym.index(c)]] for t in cases]
        dec = f'L = {lens}\ndata = []\nwhile len(data) < {{n}}:\n    data.append(huffman(L))'
        # 每筆長度不同：用 pack 長度停不了，改成把長度寫進 decoder 不公平；這裡只量步數，用最長那筆的長度逐筆跑
        steps = 0
        for t, pk in zip(cases, packs):
            lv = json.dumps({'sym': sym, 'data': t, 'limit': 10**9})
            r = json.loads(engine.judge(lv, f'pack = {pk}', dec.format(n=len(t)), '', 'en'))
            assert r['ok'], (lid, r.get('error')); steps += r['steps']
        res[lid] = steps
    return cost, res
