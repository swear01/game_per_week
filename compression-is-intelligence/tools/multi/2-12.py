import json, random
ITEMS = ['sword', 'potion', 'key', 'map', 'shield', 'lamp', 'rope']
# (seed, turns, start hp, gold, x, y, items, p_hp, p_gold, p_item)
HEROES = [(101, 30, 100, 40, 28, 30, 1, .12, .15, .06),
          (202, 30, 80, 10, 22, 36, 2, .25, .10, .10),
          (303, 30, 120, 90, 34, 24, 3, .06, .25, .04),
          (404, 30, 60, 5, 30, 28, 1, .18, .20, .08)]
def hero(seed, T, hp, gold, x, y, n, ph, pg, pi):
    r = random.Random(seed); st = dict(turn=1, hp=hp, gold=gold, x=x, y=y, items=ITEMS[:n]); V = []
    for i in range(T):
        if i:
            st = json.loads(json.dumps(st)); st['turn'] += 1
            ax = r.choice('xy'); st[ax] += r.choice([-1, 1])
            if r.random() < ph: st['hp'] = max(1, st['hp'] - r.randint(3, 15))
            if r.random() < pg: st['gold'] += r.randint(5, 30)
            if r.random() < pi and len(st['items']) < 7: st['items'].append(ITEMS[len(st['items'])])
        V.append(st)
    return V
def states(): return [hero(*h) for h in HEROES]
def cases(): return [''.join(json.dumps(s, indent=2) + '\n' for s in S) for S in states()]
SYM = list('\n ",-0123456789:[]adeghiklmnoprstuwxy{}')
