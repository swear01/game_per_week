# 早期實驗：用的是改成 Python 子集之前的工具（corpus.py、hl.py、hl3.py，已不存在），現在跑不起來，只留著當紀錄；make_levels.py 只從這裡切出原始碼字串。
import io, contextlib, zlib, random, math
with contextlib.redirect_stdout(io.StringIO()):
    from corpus import CORPUS
from hl import run
from hl3 import price3, table_from
T=table_from([s for s,w in CORPUS.values()])
def gen(N,seed=1):
    r=random.Random(seed); t=9*3600+12*60+3; txt=''; bits=''
    def clock(): return '2026-03-14 %02d:%02d:%02d' % (t//3600, t//60%60, t%60)
    def put(v,w):
        nonlocal bits; bits+=format(v,f'0{w}b')
    for k in range(1,N+1):
        name='pkg-%02d'%k; size=r.randint(300,9999)
        txt+=f'{clock()} INFO  start {name} ({size} KB)\n'; put(size,14)
        fail=r.randint(2,9) if r.random()<0.25 else 0
        put(1 if fail else 0,1)
        if fail: put(fail,4)
        p=1
        while p<=10:
            d=r.randint(0,3); t+=d; put(d,2)
            txt+=f'{clock()} INFO  {name} [{"#"*p}{"-"*(10-p)}] {p*10:3d}%\n'
            if p==fail:
                d=r.randint(0,3); t+=d; put(d,2)
                txt+=f'{clock()} WARN  retry {name}\n'; fail=0; p=0
            p+=1
        txt+=f'{clock()} INFO  done {name}\n'
        g=r.randint(0,63); t+=5+g; put(g,6)
    return txt,bits
PROG='''D = "0123456789"
def two(v):
    out(D[v // 10] + D[v % 10])
def clock():
    out("2026-03-14 ")
    two(t // 3600)
    out(":")
    two(t // 60 % 60)
    out(":")
    two(t % 60)
def num(v, w):
    s = ""
    while v:
        s = D[v % 10] + s
        v //= 10
    while len(s) < w:
        s = " " + s
    out(s)
t = 33123
for k in range(1, NN):
    name = "pkg-" + D[k // 10] + D[k % 10]
    clock()
    out(" INFO  start " + name + " (")
    num(inp(14), 1)
    out(" KB)\\n")
    r = inp(4) if inp(1) else 0
    p = 1
    while p <= 10:
        t += inp(2)
        clock()
        out(" INFO  " + name + " [")
        for i in range(10):
            out("#" if i < p else "-")
        out("] ")
        num(p * 10, 3)
        out("%\\n")
        if p == r:
            t += inp(2)
            clock()
            out(" WARN  retry " + name + "\\n")
            r = 0
            p = 0
        p += 1
    clock()
    out(" INFO  done " + name + "\\n")
    t += 5 + inp(6)
'''
txt,_=gen(1); print(gen(3,7)[0][:900])
for N in (5,20,60):
    txt,bits=gen(N); sym=''.join(sorted(set(txt+'0123456789#-KBWARNIFOstarpkgdoney()[]%:'))); w=math.ceil(math.log2(len(sym)))
    data=[sym.index(c) for c in txt]
    src=PROG.replace('NN',str(N+1)); o,_,_=run(src,bits,sym); assert o==data
    pb=price3(src,w,T)[0]
    print(f'{N:3d} 個檔案  {len(txt.splitlines()):4d} 行  raw {len(data)*w:7d}  gzip {len(zlib.compress(txt.encode(),9))*8:6d}  program {pb}  blob {len(bits)}  total {pb+len(bits)}')
