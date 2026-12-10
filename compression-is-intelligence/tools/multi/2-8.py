import random
SYM = ['\n'] + list('0123456789')
def cases():
    r = random.Random(71)
    def gam():
        k = 0
        while r.random() < 0.5 and k < 6: k += 1
        return r.randrange(2 ** k, 2 ** (k + 1))
    return ['\n'.join(str(gam()) for _ in range(m)) for m in (180, 260, 320, 220, 400)]
