# 早期實驗：用的是改成 Python 子集之前的那台暫存器 VM（vm.py，已不存在），現在跑不起來，只留著當紀錄。
import random, math, zlib, datetime
from vm import run
# ---- 產生虛構的記帳表 ----
r=random.Random(4)
ITEMS=[('Salary',45000),('Rent',12000),('Coffee',None),('Lunch',None),('Books',None),('Bus',None)]
RANGE={2:(60,150),3:(90,250),4:(200,900),5:(15,30)}
def make(nrows):
    d=datetime.date(2026,1,1); bal=50000; rows=[]
    for _ in range(nrows):
        d+=datetime.timedelta(days=r.randrange(3))
        it=r.choices(range(6),weights=[1,1,6,6,2,5])[0]
        amt=ITEMS[it][1] or r.randint(*RANGE[it])
        if it: amt=-amt
        bal+=amt; rows.append((d,it,amt,bal))
    t='| Date       | Item   | Amount | Balance |\n|------------|--------|-------:|--------:|\n'
    for d,it,amt,bal in rows:
        t+=f'| {d.isoformat()} | {ITEMS[it][0]:<6} | {amt:>6} | {bal:>7} |\n'
    return t,rows
# ---- encoder（Python 代寫）：產生 program 與 blob ----
def encode(text,rows):
    sym=sorted(set(text)|set(''.join(n for n,_ in ITEMS))); w=math.ceil(math.log2(len(sym))); I={c:i for i,c in enumerate(sym)}
    data=[I[c] for c in text]
    head=text.split('\n')[0]+'\n'
    B=lambda v,n:format(v,f'0{n}b')
    blob=''.join(B(I[c],w) for c in head)
    for name,_ in ITEMS: blob+=B(len(name),3)+''.join(B(I[c],w) for c in name)
    blob+=B(45000,16)+B(12000,16)
    prev=datetime.date(2026,1,1)
    for d,it,amt,bal in rows:
        blob+=B((d-prev).days,2)+B(it,3); prev=d
        if it>=2: blob+=B(-amt,10)
    C=lambda c:str(I[c])
    BAR,SP,DASH,COL,NL,D0=C('|'),C(' '),C('-'),C(':'),C('\n'),C('0')
    def dashes(n,colon): return f'LOOP j {n}\n OUT {DASH}\nEND\n'+(f'OUT {COL}\n' if colon else '')+f'OUT {BAR}\n'
    src=f'''
LOOP r {len(head)}
 IN c {w}
 OUT c
END
OUT {BAR}
{dashes(12,0)}{dashes(8,0)}{dashes(7,1)}{dashes(8,1)}OUT {NL}
NEW nm 64
NEW of 10
SET k 0
LOOP r 6
 STO of r k
 IN l 3
 LOOP j l
  IN c {w}
  STO nm k c
  ADD k k 1
 END
END
STO of 6 k
IN c 16
STO of 7 c
IN c 16
STO of 8 c
SET bal 50000
SET day 1
SET mon 1
LOOP r {len(rows)}
 IN t 2
 ADD day day t
 DIV t mon 8
 ADD t t mon
 AND t t 1
 ADD t t 30
 EQ z mon 2
 SUB t t z
 SUB t t z
 LT z t day
 IF z
  SUB day day t
  ADD mon mon 1
 END
 OUT {BAR}
 OUT {SP}
 ADD t {D0} 2
 OUT t
 OUT {D0}
 OUT t
 ADD t t 4
 OUT t
 OUT {DASH}
 DIV t mon 10
 ADD t t {D0}
 OUT t
 MOD t mon 10
 ADD t t {D0}
 OUT t
 OUT {DASH}
 DIV t day 10
 ADD t t {D0}
 OUT t
 MOD t day 10
 ADD t t {D0}
 OUT t
 OUT {SP}
 OUT {BAR}
 OUT {SP}
 IN it 3
 GET k of it
 ADD t it 1
 GET l of t
 SUB l l k
 LOOP j l
  ADD t k j
  GET c nm t
  OUT c
 END
 SUB l 6 l
 LOOP j l
  OUT {SP}
 END
 OUT {SP}
 OUT {BAR}
 LT z it 2
 IF z
  ADD t it 7
  GET v of t
 END
 EQ z z 0
 IF z
  IN v 10
 END
 LT z 0 it
 IF z
  SUB v 0 v
 END
 ADD bal bal v
 SET t 7
 CALL num
 OUT {SP}
 OUT {BAR}
 SET v bal
 SET t 8
 CALL num
 OUT {SP}
 OUT {BAR}
 OUT {NL}
END
DEF num
 LT z v 0
 IF z
  SUB v 0 v
 END
 SET d 1
 SET k 1
 MUL l d 10
 LT c v l
 EQ c c 0
 WHILE c
  SET d l
  ADD k k 1
  MUL l d 10
  LT c v l
  EQ c c 0
 END
 ADD k k z
 SUB k t k
 LOOP j k
  OUT {SP}
 END
 IF z
  OUT {DASH}
 END
 WHILE d
  DIV t v d
  MOD t t 10
  ADD t t {D0}
  OUT t
  DIV d d 10
 END
END
'''
    return data,w,src,blob
print('rows   chars  raw(bits)  gzip -9   program   blob   total   regs')
for n in (10,40,100,300):
    text,rows=make(n)
    data,w,src,blob=encode(text,rows)
    out,bits,regs,steps=run(src,blob,regbits=5); assert out==data
    gz=len(zlib.compress(text.encode(),9))*8
    print(f'{n:4d} {len(text):7d} {len(data)*w:9d} {gz:8d} {bits:9d} {len(blob):6d} {bits+len(blob):7d}   {regs} (w={w})')
print(make(5)[0])
