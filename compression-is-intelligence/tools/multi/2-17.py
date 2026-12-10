# 2-17 同一段雜訊，收到十次：信天翁號卡在省電模式，一直重複送同一小段摘要。鴻雁號收到十次，
# 訊號太弱，每次都錯了幾個字（看錯成別的字、漏收或多收幾個字）。傳回地球請調查小組分析。
# 那段摘要就是 2-1 第一個頻道的雜訊（開頭是 2-21 的檔頭）：玩家在這裡發現雜訊會重複。
import importlib.util, os, random
_spec = importlib.util.spec_from_file_location('m2_1', os.path.join(os.path.dirname(os.path.abspath(__file__)), '2-1.py'))
_m = importlib.util.module_from_spec(_spec); _spec.loader.exec_module(_m)
SYM = list(_m.SYM)
SUMMARY = _m.cases()[0]
# 每次收到的錯誤數：(看錯的次數上限（同一格可能被改兩次）, 漏收, 多收)；訊號強弱不一，大致上越來越清楚（兩艘船越來越近）
ERR = [(24, 3, 2), (19, 2, 2), (22, 3, 1), (15, 2, 1), (17, 1, 2), (12, 2, 1), (10, 1, 1), (11, 1, 0), (7, 1, 1), (5, 0, 1)]
def receive(seed, sub, dele, ins):
    r = random.Random(seed); s = list(SUMMARY); L = sorted(set(SUMMARY))
    for _ in range(sub):
        i = r.randrange(len(s)); s[i] = r.choice([c for c in L if c != s[i]])
    for _ in range(dele): del s[r.randrange(len(s))]
    for _ in range(ins): s.insert(r.randrange(len(s) + 1), r.choice(L))
    return ''.join(s)
def cases(): return [receive(170 + k, *e) for k, e in enumerate(ERR)]
