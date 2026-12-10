SYM = ['\n', ' '] + list('0123456789')
SIZES = [16, 9, 12, 7]
def spiral(n):
    g = [[0] * n for _ in range(n)]; x = y = 0; dx, dy = 1, 0
    for k in range(1, n * n + 1):
        g[y][x] = k
        nx, ny = x + dx, y + dy
        if not (0 <= nx < n and 0 <= ny < n and g[ny][nx] == 0): dx, dy = -dy, dx
        x, y = x + dx, y + dy
    w = len(str(n * n))
    return ''.join(''.join(' ' + str(v).rjust(w) for v in row) + '\n' for row in g)
def cases():
    return [spiral(n) for n in SIZES]
