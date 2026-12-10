# 列舉 原型/easy.js 每一題所有選項組合，用 engine 判定，核對 stars：
# 3★ 是最小的正確解、1★ 是最大的正確解，而且每一題至少有一個組合過關。
# 用法：python3 -I tools/easy_check.py（要有 node，用來讀 easy.js 和它的 easyFill）
import sys, os, re, json, subprocess, itertools
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE); PROTO = os.path.join(ROOT, '原型')
sys.path.insert(0, PROTO); from engine import judge

js = open(os.path.join(PROTO, 'levels.js'), encoding='utf-8').read()
js = re.sub(r"^  '(\d)':", r'  "\1":', js[js.index('{'):js.rindex('}') + 1], flags=re.M).replace('],\n}', ']\n}')
LV = {L['id']: L for ch in json.loads(js).values() for L in ch}

# 由 node 填好每一題的每一個組合，Python 這邊只判定，填法只有 easy.js 一份
filled = json.loads(subprocess.run(['node', '-e', '''
const fs = require('fs'); eval(fs.readFileSync(process.argv[1], 'utf8') + ';globalThis.EASY = EASY; globalThis.easyFill = easyFill');
const out = EASY.map(L => {
  const combos = L.blanks.reduce((a, b) => a.flatMap(c => b.opts.map((_, i) => [...c, i])), [[]]);
  return { id:L.id, from:L.from, limit:L.limit, stars:L.stars,
    combos: combos.map(c => ({ choice:c, dec:easyFill(L, c, 'dec')[0], enc:easyFill(L, c, 'enc')[0], used:[...easyFill(L, c, 'dec')[1]] })) };
});
console.log(JSON.stringify(out));
''', os.path.join(PROTO, 'easy.js')], capture_output=True, text=True, check=True).stdout)

bad = 0
for L in filled:
    src = LV[L['from']]; level = {'sym': src['sym'], 'limit': L['limit'], 'cases': src['cases']}
    seen, totals = set(), []
    for c in L['combos']:
        key = (c['dec'], c['enc'])
        if key in seen: continue   # 沒用到的空格換選項不會變
        seen.add(key)
        r = json.loads(judge(json.dumps(level), c['enc'], c['dec'], '', 'en'))
        tot = r['program'] + r['pack'] if r.get('ok') else None
        print(L['id'], [c['choice'][i] for i in sorted(c['used'])], tot if tot else r.get('error', '')[:70])
        if tot: totals.append(tot)
    want = [max(totals), None, min(totals)] if totals else None
    ok = totals and L['stars'][0] == want[0] and L['stars'][2] == want[2] and want[2] <= L['stars'][1] <= want[0]
    print(L['id'], 'stars', L['stars'], 'want 1★/3★', want and (want[0], want[2]), 'OK' if ok else 'MISMATCH')
    bad += not ok
sys.exit(bad)
