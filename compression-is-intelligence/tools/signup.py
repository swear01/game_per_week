# 早期實驗：用的是改成 Python 子集之前的工具（corpus.py、hl.py、hl3.py，已不存在），現在跑不起來，只留著當紀錄；make_levels.py 只從這裡切出原始碼字串。
import io,contextlib,zlib,math,random
with contextlib.redirect_stdout(io.StringIO()):
    from corpus import CORPUS
from hl import run
from hl3 import price3, table_from
T=table_from([s for s,w in CORPUS.values()])
ADJ=['Brave','Calm','Dark','Eager','Fuzzy','Grand','Happy','Icy','Jolly','Kind','Lucky','Mad','Noble','Odd','Quick','Shy']
NOUN=['Fox','Owl','Cat','Bear','Wolf','Frog','Hawk','Lynx','Mole','Newt','Orca','Puma','Seal','Toad','Wasp','Yak']
SEED=2463534242
def gen(n,seed=5):
    r=random.Random(seed); x=SEED; t=20*3600; txt='20:00:00 server start, id generator xorshift32\n'; blob=''
    def nxt():
        nonlocal x
        x^=(x<<13)&0xffffffff; x^=x>>17; x^=(x<<5)&0xffffffff; return x
    for _ in range(n):
        d=min(63,int(r.expovariate(1/12))); t+=d; a=r.randrange(16); b=r.randrange(16); num=r.randrange(100)
        blob+=format(d,'06b')+format(a,'04b')+format(b,'04b')+format(num,'07b')
        h=''.join('%08x'%nxt() for _ in range(4)); h=h[:12]+'4'+h[13:16]+'89ab'[int(h[16],16)&3]+h[17:]
        name=f'{ADJ[a]}{NOUN[b]}{num:02d}'
        txt+=f'{t//3600:02d}:{t//60%60:02d}:{t%60:02d} new player {name:<14s}id {h[:8]}-{h[8:12]}-{h[12:16]}-{h[16:20]}-{h[20:]}\n'
    return txt,blob
PROG='''out("20:00:00 server start, id generator xorshift32\\n")
D = "0123456789"
H = "0123456789abcdef"
A = ["Brave", "Calm", "Dark", "Eager", "Fuzzy", "Grand", "Happy", "Icy", "Jolly", "Kind", "Lucky", "Mad", "Noble", "Odd", "Quick", "Shy"]
B = ["Fox", "Owl", "Cat", "Bear", "Wolf", "Frog", "Hawk", "Lynx", "Mole", "Newt", "Orca", "Puma", "Seal", "Toad", "Wasp", "Yak"]
def two(v):
    out(D[v // 10] + D[v % 10])
x = SEED
t = 72000
for u in range(NUSERS):
    t += inp(6)
    two(t // 3600)
    out(":")
    two(t // 60 % 60)
    out(":")
    two(t % 60)
    out(" new player ")
    s = A[inp(4)] + B[inp(4)]
    out(s)
    two(inp(7))
    for i in range(12 - len(s)):
        out(" ")
    out("id ")
    k = 0
    for w in range(4):
        x ^= x << 13 & 4294967295
        x ^= x >> 17
        x ^= x << 5 & 4294967295
        for j in range(8):
            d = x >> 28 - 4 * j & 15
            if k == 12:
                d = 4
            if k == 16:
                d = 8 + d % 4
            out(H[d])
            if k == 7 or k == 11 or k == 15 or k == 19:
                out("-")
            k += 1
    out("\\n")
'''
for n in (20,200,1000):
    txt,blob=gen(n); sym=''.join(sorted(set(txt))); w=math.ceil(math.log2(len(sym))); data=[sym.index(c) for c in txt]
    src=PROG.replace('SEED',str(SEED)).replace("NUSERS",str(n)); o,_,_=run(src,blob,sym); assert o==data
    p=price3(src,w,T)[0]
    print(f'{n:5d} 人  raw {len(data)*w:7d}  gzip {len(zlib.compress(txt.encode(),9))*8:7d}  program {p}  blob {len(blob)}  total {p+len(blob)}   (w={w})')
print(gen(4)[0])
