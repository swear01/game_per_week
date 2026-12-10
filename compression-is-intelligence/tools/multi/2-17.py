import json
_S = json.load(open(__import__('os').path.join(__import__('os').path.dirname(__import__('os').path.dirname(__import__('os').path.abspath(__file__))), 'bacteria.json')))
SYM = ['\n', 'A', 'C', 'G', 'T']
# 參考株放在共用的 pack 第一行（不在任何一筆資料裡）；兩批各 5 份樣本。
# 樣本順序照「前一份最像下一份」排（三星一份接一份編碼）。
REF = _S['ref'][2]
SAMPLES = [s[2] for s in _S['samples']]
BATCH = [[0, 1, 2, 3, 4], [5, 6, 7, 8, 9]]
def cases(): return ['\n'.join(SAMPLES[i] for i in b) for b in BATCH]
