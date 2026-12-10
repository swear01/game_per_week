import json
_S = json.load(open(__import__('os').path.join(__import__('os').path.dirname(__import__('os').path.dirname(__import__('os').path.abspath(__file__))), 'spike.json')))['samples']
SYM = ['\n', 'A', 'C', 'G', 'T']
# 參考株放在共用的 pack 第一行（不在任何一筆資料裡）；兩批各 5 份樣本。
REF = _S[0][1]
BATCH = [[1, 3, 5, 8, 11], [14, 15, 17, 20, 22]]
def cases(): return ['\n'.join(_S[i][1] for i in b) for b in BATCH]
