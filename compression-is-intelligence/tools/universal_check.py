# 萬用解檢查：12 行的自適應算術編碼（關卡設計.md「萬用解的威脅」）不能拿三星。
# 它的大小用下限估：program 約 390 bits，加上每一筆各自從空白次數表開始、邊解邊數的理論碼長（Laplace 估計）。
# 實際的萬用解只會比這個大，所以下限都超過三星門檻就安全。邊解邊數每個字至少要 10 步，
# 字數 × 10 超過步數上限的題目，萬用解跑不完，也算安全。只讀 原型/levels.js。
# 用法：python3 -I tools/universal_check.py
import os, re, json, math
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
js = open(os.path.join(ROOT, '原型', 'levels.js'), encoding='utf-8').read()
js = re.sub(r"^  '(\d)':", r'  "\1":', js[js.index('{'):js.rindex('}') + 1], flags=re.M).replace('],\n}', ']\n}')
PROGRAM = 390
SKIP = {'1-10'}   # 真亂數：三星就是原封不動，萬用解本來就碰不到

def adaptive(text, k):   # 每個字的碼長 log2((已讀總數 + k) / (這個字已出現次數 + 1))
    cnt, bits = {}, 0.0
    for i, c in enumerate(text):
        bits += math.log2((i + k) / (cnt.get(c, 0) + 1)); cnt[c] = cnt.get(c, 0) + 1
    return bits

bad = 0
for L in (L for ch in json.loads(js).values() for L in ch if not L.get('free')):   # 第零章不計分，沒有星
    ts = L['cases'] if 'cases' in L else [L['data']]
    u = PROGRAM + math.ceil(sum(adaptive(t, len(L['sym'])) for t in ts))
    slow = sum(map(len, ts)) * 10 > L.get('limit', 5_000_000)
    ok = L['id'] in SKIP or u > L['stars'][2] or slow
    bad += not ok
    print(f"{L['id']:5s} 萬用解下限 {u:7d}  三星 {L['stars'][2]:7d}  {'OK' if ok else '萬用解可能拿三星'}{'（步數擋住）' if slow and u <= L['stars'][2] else ''}")
print('all ok' if not bad else f'{bad} problem(s)'); raise SystemExit(bool(bad))
