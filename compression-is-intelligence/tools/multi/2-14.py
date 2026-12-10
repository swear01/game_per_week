import random
SYM = ['F', 'P']
# 每條線一批 100 個；每批開頭 8 個是機台暖機，瑕疵多，之後很少
# (暖機的瑕疵率, 平常的瑕疵率)
LINES = [(.35, .004), (.28, .006), (.42, .003), (.32, .005), (.38, .002), (.25, .007)]
def cases():
    out = []
    for k, (hot, cold) in enumerate(LINES):
        r = random.Random(1400 + k)
        out.append(''.join('F' if r.random() < (hot if i % 100 < 8 else cold) else 'P' for i in range(2000)))
    return out
