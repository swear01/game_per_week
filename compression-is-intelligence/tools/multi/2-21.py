import random, datetime, heapq
SYM = ['0', '1']
# 2-21 船長收著的封包（信天翁號最後的封包）：船員幫家裡記的帳（和 1-4 同一種），用船長為信天翁號寫的老派程式壓過。
# 日期是鴻雁號發射前兩年（2024），信天翁號失聯前。
ITEMS = [('Salary', 45000), ('Rent', 12000), ('Coffee', None), ('Snacks', None), ('Books', None), ('Soap', None)]
RANGE = {2: (60, 150), 3: (90, 250), 4: (200, 900), 5: (15, 30)}
SEEDS = [(4, 36), (7, 32), (11, 34)]

def ledger(seed, nrows):
    r = random.Random(seed)
    d = datetime.date(2024, 1, 1); bal = 50000; rows = []
    for _ in range(nrows):
        d += datetime.timedelta(days=r.randrange(3))
        it = r.choices(range(6), weights=[1, 1, 6, 6, 2, 5])[0]
        amt = ITEMS[it][1] or r.randint(*RANGE[it])
        if it: amt = -amt
        bal += amt; rows.append((d, it, amt, bal))
    t = '| Date       | Item   | Amount | Balance |\n|------------|--------|-------:|--------:|\n'
    for d, it, amt, bal in rows:
        t += f'| {d.isoformat()} | {ITEMS[it][0]:<6} | {amt:>6} | {bal:>7} |\n'
    return t, rows

def pack(text):
    b = text.encode(); cnt = {}
    for c in b: cnt[c] = cnt.get(c, 0) + 1
    depth = {c: 0 for c in cnt}; tie = 256
    items = [(f, c, [c]) for c, f in sorted(cnt.items())]; heapq.heapify(items)
    while len(items) > 1:
        a = heapq.heappop(items); bb = heapq.heappop(items)
        for c in a[2] + bb[2]: depth[c] += 1
        heapq.heappush(items, (a[0] + bb[0], tie, a[2] + bb[2])); tie += 1
    assert max(depth.values()) < 32
    order = sorted(cnt, key=lambda c: (depth[c], c)); code = 0; prevl = depth[order[0]]; codes = {}
    for i, c in enumerate(order):
        if i: code = (code + 1) << (depth[c] - prevl)
        prevl = depth[c]; codes[c] = format(code, f'0{prevl}b')
    bits = format(len(cnt), '08b') + ''.join(format(c, '08b') + format(depth[c], '05b') for c in order) + ''.join(codes[c] for c in b)
    return bits, order, depth, codes

def cases():
    return [pack(ledger(s, n)[0])[0] for s, n in SEEDS]
