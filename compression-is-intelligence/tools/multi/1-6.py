SYM = ['.', '#', '\n']
def pat(rows, ox, oy):
    return [(x + ox, y + oy) for y, r in enumerate(rows) for x, c in enumerate(r) if c == '#']
def frames(cells, W, H, G):
    live = set(cells); out = ''
    for g in range(G):
        for y in range(H):
            out += ''.join('#' if (x, y) in live else '.' for x in range(W)) + '\n'
        out += '\n'
        nb = {}
        for (x, y) in live:
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    if dx or dy:
                        p = (x + dx, y + dy)
                        if 0 <= p[0] < W and 0 <= p[1] < H: nb[p] = nb.get(p, 0) + 1
        live = {p for p, c in nb.items() if c == 3 or (c == 2 and p in live)}
    return out
P = [(['.##','##.','.#.'],24,24,40,None),(['......#.','##......','.#...###'],20,14,131,None),
     (['.#.','..#','###'],12,12,30,None),(['.#.....','...#...','##..###'],32,24,40,None),
     (['..###...###..','.............','#....#.#....#','#....#.#....#','#....#.#....#','..###...###..','.............','..###...###..','#....#.#....#','#....#.#....#','#....#.#....#','.............','..###...###..'],15,15,30,None),
     (['.#..#','#....','#...#','####.'],30,10,40,22)]
def cells_of(r, W, H, ox):
    return pat(r, ox if ox is not None else (W - len(r[0])) // 2, (H - len(r)) // 2)
def cases():
    return [frames(cells_of(r, W, H, ox), W, H, G) for r, W, H, G, ox in P]
