# 2-20 船長的資料夾：船長這兩年自己整理的信天翁號資料，交給調查小組。每一份都有封面（檔名的大字）、
# 信天翁號每天送回的資料量、船長的筆記、信天翁號日誌的索引（關鍵字和出現在第幾天）、失聯前的線路紀錄（每秒一格，E 是收壞的一格）。
# 五種資料各有各的壓法，這題教的是看出每一段是哪一種。
import random
F = {
 'R': ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
 'U': ["#...#"] * 6 + [".###."],
 'N': ["#...#", "##..#", "##..#", "#.#.#", "#..##", "#..##", "#...#"],
 'L': ["#...."] * 6 + ["#####"],
 'E': ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
 'G': [".###.", "#...#", "#....", "#.###", "#...#", "#...#", ".###."],
 'T': ["#####"] + ["..#.."] * 6,
 'H': ["#...#"] * 3 + ["#####"] + ["#...#"] * 3,
 'O': [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
 'A': [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
 'I': ["#####"] + ["..#.."] * 5 + ["#####"],
 'V': ["#...#"] * 4 + [".#.#.", ".#.#.", "..#.."],
}
def banner(word, sx=3, sy=2, pad=3):
    line = [''] * 7
    for ch in word:
        for r in range(7): line[r] += F[ch][r] + '.'
    width = len(line[0]) * sx + 2 * pad
    rows = [' ' * width] * sy
    for y in range(7 * sy):
        row = ''.join(c * sx for c in line[y // sy]).replace('.', ' ')
        rows.append(' ' * pad + row + ' ' * pad)
    rows += [' ' * width] * sy
    return '\n'.join(rows) + '\n'
PROSE = [
 'The official report runs to four pages and says almost nothing. It lists the date of the last packet, the name of the antenna that was listening, and the words communications fault. I have read it more times than I can count. Everything in this folder is what the report left out: the small numbers, the letters, the gaps between the signals.',
 'For six years the Albatross sent home a little every day. On good days it was a long file of pictures and logs; on bad days only the status lines. If you plot the daily totals they look like noise, but they are not. Most days are small, a few are huge, and in the last months the huge days stop altogether.',
 'Tom wrote that the generator was making a strange noise. Two letters later he wrote that they restarted it by hand. Nobody on the ground asked him about it, because nobody on the ground saw those letters. They came to me, and I put them in a drawer, and I told myself it was nothing.',
 'The index is mine. I went through every log from its last 480 days and wrote down the days on which each word appears. Reactor appears more often toward the end. Headache appears for the first time on day 384. Turn appears on the last day of all.',
 'The link record from the final month is mostly dots. Each dot is a second in which the packet arrived whole. The errors are rare at first, then they come in clusters, and then the record simply ends. I wrote the program that made those packets. I would know its rhythm anywhere.',
 'I asked to command this ship so that I could keep listening. The board agreed because the ship was going the same way anyway. They think I am chasing a ghost. Perhaps I am. But a ghost does not repeat itself, and the noise on channel one does.',
]
TERMS = """airlock,alarm,antenna,battery,birthday,blanket,bread,cable,captain,coffee,cold,dark,dinner,doctor,dream,engine,fan,filter,fuel,garden,generator,greenhouse,hatch,headache,heater,home,lamp,letter,lettuce,link,medicine,meeting,music,noise,orbit,oxygen,packet,panel,pepper,pump,radio,reactor,repair,shift,signal,sleep,solar,soup,spare,storm,sun,potato,telescope,tired,tofu,turn,valve,water,window,wrench""".split(',')
# (word, seed, prose paragraphs, numbers, terms, sparse length)
CFG = [('LOG', 31, [0, 1], 30, 10, 320), ('AIR', 32, [2, 3, 4], 30, 10, 320), ('NAV', 33, [5, 0], 30, 10, 320)]
def parts():
    out = []
    for word, seed, ps, nn, nt, ns in CFG:
        r = random.Random(seed)
        nums = [str(int(10 ** r.uniform(2, 5))) for _ in range(nn)]
        idx = []
        for t in sorted(r.sample(TERMS, nt)):
            k = r.choice([2, 2, 3, 3, 4, 5, 6, 8, 10]); p = r.randint(1, 60); pg = [p]
            while len(pg) < k:
                p += 1 + int(r.expovariate(1 / 30))
                if p > 480: break
                pg.append(p)
            idx.append((t.capitalize(), pg))
        srv = ''.join('E' if r.random() < 0.02 else '.' for _ in range(ns))
        out.append(dict(word=word, ban=banner(word), nums=nums, txt='\n\n'.join(PROSE[i] for i in ps), idx=idx, srv=srv))
    return out
def text(p):
    return (p['ban'] + '\n'.join(p['nums']) + '\n' + p['txt'] + '\n' +
            '\n'.join(w + ' ' + ', '.join(map(str, pg)) for w, pg in p['idx']) + '\n' + p['srv'] + '\n')
def cases(): return [text(p) for p in parts()]
SYM = sorted(set(''.join(cases())))
