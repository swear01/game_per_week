import random
SYM = ['.', '-', '+', '#']
# 一天 24 小時，每小時 72 個字；四個時段的訊號分布固定，每天有一點點偏差
SEG = [(0, 7, [.80, .15, .04, .01]), (7, 12, [.05, .15, .40, .40]), (12, 19, [.02, .08, .20, .70]), (19, 24, [.45, .35, .15, .05])]
def cases():
    out = []
    for d in range(5):
        r = random.Random(1500 + d); s = ''
        for a, b, w in SEG:
            w = [x * r.uniform(.5, 1.8) for x in w]
            s += ''.join(r.choices('.-+#', weights=w)[0] for _ in range((b - a) * 72))
        out.append(s)
    return out
