# 第零章「發射前」：只教寫程式，不計分。每題對應說明書的一頁（guide），第一次進題目時自動翻到那頁。
# 資料是任務的公開資訊；藏了三個很淺的提示（船員有農藝師、貨艙多半是種子還有核燃料、加注紀錄有燃料棒），從不解釋。
# 用法：python3 -I tools/ch0.py 用目前的 engine 跑一遍作者解，確認每題都解得出來。

def _crew():
    line = '=' * 30 + '\n'
    roles = ['CAPTAIN', 'COMMS OFFICER', 'PLANETARY SCIENTIST', 'BIOLOGIST', 'MATHEMATICIAN', 'ENGINEER', 'AGRONOMIST', 'COOK']
    return line + 'CREW\n' + line + ''.join(r + '\n' for r in roles) + line

CARGO = ['WATER', 'OXYGEN', 'SEEDS', 'SEEDS', 'TOOLS', 'SEEDS', 'SPARE PARTS', 'SEEDS', 'MEDICINE', 'SEEDS', 'RATIONS', 'NUCLEAR FUEL']
def _cargo(): return ''.join(f'BAY {i + 1} {c}\n' for i, c in enumerate(CARGO))

def _panels(): return ''.join(f'PANEL {r}{c} OK\n' for r in 'ABCDEF' for c in '12345678')

WIND = [34, 31, 29, 33, 27, 22, 18, 15, 12, 9, 8, 11, 14, 19, 24, 28, 31, 36, 38, 35, 30, 26, 21, 17]   # 每小時的風速，30 以下（含 30）才能發射
def _weather(): return ''.join(f'{h:02d} WIND {w} {"GO" if w <= 30 else "HOLD"}\n' for h, w in enumerate(WIND))

TANKS = [('A', 'LIQUID OXYGEN'), ('B', 'LIQUID OXYGEN'), ('C', 'LIQUID HYDROGEN'), ('D', 'LIQUID HYDROGEN'), ('E', 'WATER'), ('F', 'NITROGEN')]
def _fuel(): return ''.join(f'TANK {k}: {w}: FULL\n' for k, w in TANKS) + 'CORE: FUEL RODS: LOADED\n'

NOTICE = 'ALL CREW TO THE PAD. HATCH CLOSES AT FIVE. LAUNCH AT SIX. GOOD LUCK.'
def _countdown(): return ''.join(f'{n}\n' for n in range(10, 0, -1)) + 'LIFTOFF\n'

# 題目給的 encoder：先用 10 個 bits 寫長度（照 read 那頁教的），再把每個字的編號寫成 5 個 bits。玩家只要寫 decoder 把它讀回來
NOTICE_ENC = '''pack = []
for k in range(10):
    pack.append((len(data) >> (9 - k)) & 1)
for c in data:
    for k in range(5):
        pack.append((c >> (4 - k)) & 1)
'''

LEVELS = [
    dict(id='0-1', name='第一則訊息', en='The First Message', guide='write', data='THIS IS GROUND CONTROL. IF YOU CAN READ THIS, YOU ARE READY.'),
    dict(id='0-2', name='船員名單', en='The Crew List', guide='values', data=_crew()),
    dict(id='0-3', name='補給清單', en='The Cargo Manifest', guide='lists', data=_cargo()),
    dict(id='0-4', name='太陽能板', en='The Solar Panels', guide='loops', data=_panels()),
    dict(id='0-5', name='發射場的天氣', en='Launch Site Weather', guide='loops', data=_weather()),
    dict(id='0-6', name='燃料加注', en='Fuelling', guide='funcs', data=_fuel()),
    dict(id='0-7', name='發射公告', en='The Launch Notice', guide='read', data=NOTICE, enc=NOTICE_ENC),
    dict(id='0-8', name='倒數', en='Countdown', guide=None, data=_countdown(),
         outro='點火。你不在看台上。', outroEn='Ignition. You are not in the stands.'),
]

# 作者解：每題一支照該頁教的寫法的 decoder（0-7 用題目給的 encoder）
SOLUTIONS = {
    '0-1': "data = 'THIS IS GROUND CONTROL. IF YOU CAN READ THIS, YOU ARE READY.'",
    '0-2': """line = '=' * 30 + '\\n'
data = line + 'CREW\\n' + line
data += 'CAPTAIN\\nCOMMS OFFICER\\nPLANETARY SCIENTIST\\nBIOLOGIST\\nMATHEMATICIAN\\nENGINEER\\nAGRONOMIST\\nCOOK\\n'
data += line""",
    '0-3': """bays = ['WATER', 'OXYGEN', 'SEEDS', 'SEEDS', 'TOOLS', 'SEEDS', 'SPARE PARTS', 'SEEDS', 'MEDICINE', 'SEEDS', 'RATIONS', 'NUCLEAR FUEL']
d = '0123456789'
data = ''
for i in range(len(bays)):
    n = i + 1
    s = d[n % 10]
    if n >= 10:
        s = d[n // 10] + s
    data += 'BAY ' + s + ' ' + bays[i] + '\\n'""",
    '0-4': """data = ''
for r in range(6):
    for c in range(8):
        data += 'PANEL ' + 'ABCDEF'[r] + '12345678'[c] + ' OK\\n'""",
    '0-5': """wind = [34, 31, 29, 33, 27, 22, 18, 15, 12, 9, 8, 11, 14, 19, 24, 28, 31, 36, 38, 35, 30, 26, 21, 17]
d = '0123456789'
data = ''
for h in range(24):
    w = wind[h]
    s = d[w % 10]
    if w >= 10:
        s = d[w // 10] + s
    data += d[h // 10] + d[h % 10] + ' WIND ' + s
    if w <= 30:
        data += ' GO\\n'
    else:
        data += ' HOLD\\n'""",
    '0-6': """def tank(k, what):
    return 'TANK ' + k + ': ' + what + ': FULL\\n'

data = tank('A', 'LIQUID OXYGEN') + tank('B', 'LIQUID OXYGEN')
data += tank('C', 'LIQUID HYDROGEN') + tank('D', 'LIQUID HYDROGEN')
data += tank('E', 'WATER') + tank('F', 'NITROGEN')
data += 'CORE: FUEL RODS: LOADED\\n'""",
    '0-7': """data = []
n = read(10)
for i in range(n):
    data.append(read(5))""",
    '0-8': """d = '0123456789'
data = '10\\n'
for n in range(9, 0, -1):
    data += d[n] + '\\n'
data += 'LIFTOFF\\n'""",
}

def build():   # 給 make_levels.py：轉成 levels.js 的格式
    out = []
    for L in LEVELS:
        if L.get('enc'): assert len(set(L['data'])) <= 32 and len(L['data']) < 1024, L['id']   # enc 每字 5 bits、長度 10 bits
        x = {'id': L['id'], 'name': L['name'], 'en': L['en'], 'sym': sorted(set(L['data'])), 'data': L['data'],
             'stars': [None, None, None], 'challenge': False, 'free': True}
        for k in ('guide', 'enc', 'outro', 'outroEn'):
            if L.get(k): x[k] = L[k]
        out.append(x)
    return out

if __name__ == '__main__':
    import os, sys, json
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), '原型'))
    from engine import judge
    bad = 0
    for L in build():
        level = {'sym': L['sym'], 'limit': 5_000_000, 'data': L['data']}
        r = json.loads(judge(json.dumps(level), L.get('enc', ''), SOLUTIONS[L['id']], '', 'en'))
        ok = r.get('ok'); bad += not ok
        print(L['id'], L['name'], 'ok' if ok else f"FAIL line {r.get('line')}: {r.get('error')}", f"syms={len(L['sym'])} chars={len(L['data'])}")
    print('all ok' if not bad else f'{bad} failed'); sys.exit(bool(bad))
