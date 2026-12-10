# 2-20 船長的資料夾：船長這兩年自己整理的資料，交給調查小組。內容目前仍是前面幾題的資料混在一起。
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
 "A folder is only a box, and what matters is what you can fit inside it. Every file in the box was written once, copied many times and opened rarely, so the same bytes sit on the disk again and again. A good archiver notices the repeats and keeps a single copy, together with a short note that says where else the copy belongs.",
 "Numbers behave differently from words. A list of file sizes has no phrases to repeat, but it has a shape: small files are common and huge files are rare, so most sizes have only three or four digits. Once you know the shape you can spend fewer bits on the likely sizes and more on the odd ones, and the average drops.",
 "Pictures made of a few flat colours are the easiest of all. A row of a sign is mostly empty, then a thick stroke, then empty again, and the next row is nearly the same as this one. Describing the strokes instead of the pixels turns thousands of characters into a few dozen numbers.",
 "An index at the back of a book lists each term with the pages where it appears. The terms are sorted, so neighbours share their first letters, and the page numbers only ever grow. Nobody needs the full number twice, only the step from one page to the next.",
 "A server log can be silent for hours. When something goes wrong a single letter appears, and then the silence returns. The cheapest way to store such a day is to count the quiet stretches between the events and to forget the quiet itself.",
 "Old tape drives could not seek, so programs were written to read the archive once from start to end. The decoder had to remember everything it needed in a few small tables, and the encoder had to arrange the data so that the tables were enough. That habit still shapes the tools we use today.",
]
TERMS = """abacus,abstract,address,almanac,antenna,archive,ardour,arrow,atlas,audit,backlog,ballast,beacon,binder,bit,block,bobbin,bookmark,bridge,buffer,bulletin,cabinet,cable,cache,cadence,canvas,carbon,cartridge,catalogue,channel,chapter,checksum,cipher,circuit,clerk,clock,code,codebook,column,compass,counter,courier,cursor,dial,diary,dictionary,digit,dispatch,docket,drawer,dynamo,echo,edition,envelope,errata,exchange,fax,ferry,filament,filing,folio,footnote,frequency,fuse,gauge,gazette,glossary,graph,grid,harbour,header,hinge,index,ink,junction,keyboard,ledger,lever,lexicon,library,lighthouse,line,lookup,magnet,manifest,margin,memo,meter,microfilm,node,notation,octave,office,packet,page,parcel,pointer,postmark,pulse,quill,queue,receipt,register,relay,ribbon,roster,schedule,signal,spool,stamp,switchboard,tape,telegram,terminal,timetable,transcript,transmitter,tube,wire""".split(',')
# (word, seed, prose paragraphs, numbers, terms, sparse length)
CFG = [('RUN', 31, [0, 1], 30, 10, 320), ('TEN', 32, [2, 3, 4], 30, 10, 320), ('HUT', 33, [5, 0], 30, 10, 320)]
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
