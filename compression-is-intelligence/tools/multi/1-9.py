SYM = list('0123456789.')
def cases():
    S = 10 ** 1010
    def at(x):
        t = S // x; s = t; k = 1
        while t:
            t //= x * x; k += 2; s += t // k * (2 - k % 4)
        return s
    n = 4 * (4 * at(5) - at(239))
    d = str(n)[:1000]
    return [d[0] + '.' + d[1:]]
