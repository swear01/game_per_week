import random
ITEMS = [('Salary', 45000), ('Rent', 12000), ('Coffee', None), ('Snacks', None), ('Books', None), ('Soap', None)]
RANGE = {2: (60, 150), 3: (90, 250), 4: (200, 900), 5: (15, 30)}
MDAYS = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
MONTHS = [(1, 50000, 11), (2, 31250, 12), (6, 78100, 13), (11, 22000, 14)]   # month, opening balance, seed
ROWS = 22
def month(m, bal, seed):
    r = random.Random(seed); day = 1; rows = []
    for _ in range(ROWS):
        day += r.randrange(3)
        if day > MDAYS[m - 1]: break
        it = r.choices(range(6), weights=[1, 1, 6, 6, 2, 5])[0]
        amt = ITEMS[it][1] or r.randint(*RANGE[it])
        if it: amt = -amt
        bal += amt; rows.append((day, it, amt, bal))
    return rows
def text(m, bal0, rows):
    t = '| Date       | Item   | Amount | Balance |\n|------------|--------|-------:|--------:|\n'
    for d, it, amt, bal in rows:
        t += f'| 2026-{m:02d}-{d:02d} | {ITEMS[it][0]:<6} | {amt:>6} | {bal:>7} |\n'
    return t
def data():
    return [(m, b, month(m, b, s)) for m, b, s in MONTHS]
def cases():
    return [text(m, b, rows) for m, b, rows in data()]
SYM = sorted(set(''.join(cases())))
