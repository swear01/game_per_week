import random, base64, datetime
SYM = sorted('ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/')
HDR = '| Date       | Item   | Amount | Balance |\n'
DASH = '|------------|--------|-------:|--------:|\n'
RANGE = {2: (60, 150), 3: (90, 250), 4: (200, 900), 5: (15, 30)}
# (seed, rows, start month, start balance, salary, rent, six item names)
SPEC = [
    (4, 31, 1, 50000, 45000, 12000, ['Salary', 'Rent', 'Coffee', 'Lunch', 'Books', 'Bus']),
    (11, 22, 3, 31500, 38000, 9500, ['Pay', 'Fees', 'Tea', 'Dinner', 'Games', 'Tram']),
    (23, 25, 6, 62000, 51000, 14800, ['Wages', 'Lease', 'Bread', 'Pizza', 'Shoes', 'Taxi']),
    (37, 19, 9, 24800, 41200, 11000, ['Income', 'Rent', 'Latte', 'Ramen', 'Gifts', 'Metro']),
]
def ledger(spec):
    seed, n, mon, bal0, sal, rent, names = spec
    r = random.Random(seed); d = datetime.date(2026, mon, 1); bal = bal0; rows = []
    for _ in range(n):
        d += datetime.timedelta(days=r.randrange(3))
        it = r.choices(range(6), weights=[1, 1, 6, 6, 2, 5])[0]
        amt = [sal, rent][it] if it < 2 else r.randint(*RANGE[it])
        if it: amt = -amt
        bal += amt; rows.append((d, it, amt, bal)); assert bal > 0
    t = HDR + DASH
    for d, it, amt, bal in rows:
        t += f'| {d.isoformat()} | {names[it]:<6} | {amt:>6} | {bal:>7} |\n'
    return t, rows
def texts(): return [ledger(s)[0] for s in SPEC]
def cases(): return [base64.b64encode(t.encode()).decode() for t in texts()]
