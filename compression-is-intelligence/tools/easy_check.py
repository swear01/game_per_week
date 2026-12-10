# 拿 原型/easy.js 每一題 tries 的所有組合用 engine 判定，核對 stars：
# 作者的答案要過關而且最小（3★），1★ 是 tries 裡最大的正確解。
# 用法：python3 -I tools/easy_check.py [另外的 .js（裡面 EASY.push(...)）…] [只看的題號，例如 1-4 …]
# （要有 node，用來讀 easy.js 和它的 easyFill）。點選格沒寫 tries 就試全部 options。
import sys, os, re, json, subprocess
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE); PROTO = os.path.join(ROOT, '原型')
sys.path.insert(0, PROTO); from engine import judge

js = open(os.path.join(PROTO, 'levels.js'), encoding='utf-8').read()
js = re.sub(r"^  '(\d)':", r'  "\1":', js[js.index('{'):js.rindex('}') + 1], flags=re.M).replace('],\n}', ']\n}')
LV = {L['id']: L for ch in json.loads(js).values() for L in ch}

# 由 node 把每一題 tries 的每一種組合填進範本，Python 這邊只判定；填法只有 easy.js 一份
node = subprocess.run(['node', '-e', '''
const fs = require('fs'); eval(process.argv.slice(1).map(f => fs.readFileSync(f, 'utf8')).join(';\\n') + ';globalThis.EASY = EASY; globalThis.easyFill = easyFill');
const out = EASY.map(L => {
  const combos = L.blanks.reduce((a, b) => a.flatMap(c => (b.tries ?? b.options).map(t => [...c, t])), [[]]);
  return { id:L.id, from:L.from, limit:L.limit, stars:L.stars, answer:L.blanks.map(b => b.answer),
    combos: combos.map(c => ({ fill:c, dec:easyFill(L, c, 'dec'), enc:easyFill(L, c, 'enc') })) };
});
console.log(JSON.stringify(out));
''', os.path.join(PROTO, 'easy.js'), *[a for a in sys.argv[1:] if a.endswith('.js')]], capture_output=True, text=True)
if node.returncode: sys.exit(node.stderr)   # easy.js 寫壞時看得到 node 的錯誤
only = [a for a in sys.argv[1:] if not a.endswith('.js')]
filled = [L for L in json.loads(node.stdout) if not only or L['from'] in only]
missing = set(only) - {L['from'] for L in filled}
if missing or not filled: sys.exit(f'no such level: {sorted(missing) or only}')

bad = 0
for L in filled:
    src = LV[L['from']]; level = {'sym': src['sym'], 'limit': L['limit'], **{k: src[k] for k in ('cases', 'data') if k in src}}
    totals, best = [], None
    for c in L['combos']:
        r = json.loads(judge(json.dumps(level), c['enc'], c['dec'], '', 'en'))
        tot = r['program'] + r['pack'] if r.get('ok') else None
        print(L['id'], c['fill'], tot if tot else r.get('error', '')[:70])
        if tot: totals.append(tot)
        if tot and c['fill'] == L['answer']: best = tot
    want = [max(totals), None, min(totals)] if totals else None
    ok = totals and best == want[2] and L['stars'][0] == want[0] and L['stars'][2] == want[2] and want[2] <= L['stars'][1] <= want[0]
    print(L['id'], 'stars', L['stars'], 'want 1★/3★', want and (want[0], want[2]), 'OK' if ok else 'MISMATCH')
    bad += not ok
sys.exit(bad)
