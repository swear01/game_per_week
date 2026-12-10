# signs in a 5x7 font, each glyph cell 6 wide (5 + gap), scaled x3 wide, x2 tall, 1 blank band (2 rows) above and below.
F = {
 'A': [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
 'B': ["####.", "#...#", "#...#", "####.", "#...#", "#...#", "####."],
 'E': ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
 'I': ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "#####"],
 'N': ["#...#", "##..#", "##..#", "#.#.#", "#..##", "#..##", "#...#"],
 'R': ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
 'T': ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
}
LETTERS = 'ABEINRT'   # glyph index = position here
WORDS = ['BAR', 'TEA', 'INN', 'RENT']
SYM = ['\n', ' ', '#']
def render(w):
    rows = []
    for y in range(18):
        r = ''
        for ch in w:
            for x in range(18):
                c = x // 3
                on = 0 < y // 2 < 8 and c < 5 and F[ch][y // 2 - 1][c] == '#'
                r += '#' if on else ' '
        rows.append(r)
    return '\n'.join(rows) + '\n'
def cases(): return [render(w) for w in WORDS]
def atlas(): return ''.join(F[c][r][k] == '#' and '1' or '0' for c in LETTERS for r in range(7) for k in range(5))
