// 快速體驗：程式大部分寫好了，玩家只在一兩個空格裡打字，填進關鍵的部分。
// 資料借正式題目（from）。dec 是畫面上的 decoder，enc 是看不到的 encoder；兩邊的 {k} 都換成第 k 格填的字。
// 每一格：answer 是作者的答案，tries 是 tools/easy_check.py 拿來試的答案（算 stars 用），int 是只能填這個範圍的整數；
// options 是選擇題（下拉選單），選項也是 easy_check 要試的答案。
const EASY = [
  { id:'e1-1', from:'1-1', name:'一切正常', en:'All Systems Normal', limit:1000000,
    hint:{ zh:'一筆資料裡，什麼在重複？最多重複幾次？\n字母有幾種可能？各要用幾個 bits 存？',
           en:'In one report, what repeats? At most how many times?\nHow many letters are possible? How many bits does each number need?' },
    stars:[497, 445, 413],
    blanks:[
      { answer:'5', int:[1, 32], tries:['4', '5', '6', '8'] },
      { answer:'11', int:[1, 32], tries:['10', '11', '12', '16'] },
      { answer:'[key] * n', options:['[key] * n', '[key]', 'key * n'] },
    ],
    dec:`key = read({0})
n = read({1})
data = {2}
`,
    enc:`def put(p, v, w):
    for i in range(w):
        p.append(v >> (w - 1 - i) & 1)
pack = [[]]
for d in data:
    p = []
    put(p, d[0], {0})
    put(p, len(d), {1})
    pack.append(p)
` },

  { id:'e1-2', from:'1-2', name:'轉一圈看到的星星', en:'Stars in One Turn', limit:1000000,
    hint:{ zh:'旋轉艙轉一圈看到的星星，要記幾顆？\n最多轉了幾圈？這兩個數各要用幾個 bits 存？',
           en:'How many stars does one turn show? How many turns at most?\nHow many bits does each of those two numbers need?' },
    stars:[619, 581, 573],
    blanks:[
      { answer:'4', int:[1, 32], tries:['3', '4', '5', '6'] },
      { answer:'7', int:[1, 32], tries:['6', '7', '8', '16'] },
      { answer:'unit * t', options:['unit * t', 'unit', '[unit] * t'] },
    ],
    dec:`unit = []
for i in range(read({0})):
    unit.append(read(5))
t = read({1})
data = {2}
`,
    enc:`def put(p, v, w):
    for i in range(w):
        p.append(v >> (w - 1 - i) & 1)
pack = [[]]
for d in data:
    p = []
    m = 1
    k = 0
    while k < len(d):
        if d[k] != d[k % m]:
            m += 1
            k = 0
        else:
            k += 1
    put(p, m, {0})
    for i in range(m):
        put(p, d[i], 5)
    put(p, len(d) // m, {1})
    pack.append(p)
` },

  { id:'e1-3', from:'1-3', name:'校準訊號', en:'Calibration Signal', limit:2000000,
    hint:{ zh:'每一筆從哪個數字開始？往後看多遠？\n最大的數字有多大？這些數字裡，哪些要寫出來？',
           en:'Where does each signal start? How far does it look ahead?\nHow big can the numbers get? Which of them get written out?' },
    stars:[763, 745, 729],
    blanks:[
      { answer:'20', int:[1, 32], tries:['19', '20', '21', '24'] },
      { answer:'12', int:[1, 32], tries:['11', '12', '13', '16'] },
      { answer:'prime(n)', options:['prime(n)', '1', 'n % 2'] },
    ],
    dec:`def f(n):
    if n:
        f(n // 10)
        data.append(n % 10)
def prime(n):
    d = 2
    while d * d <= n:
        if n % d == 0:
            return 0
        d += 1
    return 1
data = []
n = read({0})
for i in range(read({1})):
    if {2}:
        if data:
            data.append(10)
        f(n)
    n += 1
`,
    enc:`def put(p, v, w):
    for i in range(w):
        p.append(v >> (w - 1 - i) & 1)
pack = [[]]
for d in data:
    p = []
    ns = []
    v = 0
    for c in d:
        if c == 10:
            ns.append(v)
            v = 0
        else:
            v = v * 10 + c
    ns.append(v)
    put(p, ns[0], {0})
    put(p, ns[len(ns) - 1] - ns[0] + 1, {1})
    pack.append(p)
` },

  { id:'e1-4', from:'1-4', name:'月底記帳', en:'Month-End Expenses', limit:1000000,
    hint:{ zh:'月初帳上有多少錢？前後兩筆最多隔幾天？\n不是薪水也不是房租的那一筆，最多多少錢？各要用幾個 bits 存？',
           en:'How much is in the account at the start of the month? At most how many days between two entries?\nFor an entry that is neither salary nor rent, how big can the amount get? How many bits does each need?' },
    stars:[3848, 3668, 3498],
    blanks:[
      { answer:'17', int:[1, 32], tries:['16', '17', '18', '20'] },
      { answer:'2', int:[1, 32], tries:['1', '2', '3', '4'] },
      { answer:'10', int:[1, 32], tries:['9', '10', '11', '12'] },
    ],
    dec:`D = "0123456789"
N = ["Salary", "Rent  ", "Coffee", "Snacks", "Books ", "Soap  "]
def two(v):
    return D[v // 10] + D[v % 10]
def num(v, w):
    s = ""
    n = abs(v)
    while n:
        s = D[n % 10] + s
        n //= 10
    if v < 0:
        s = "-" + s
    return " " * (w - len(s)) + s
mon = read(4)
bal = read({0})
day = 1
data = "| Date       | Item   | Amount | Balance |\\n|------------|--------|-------:|--------:|\\n"
for i in range(22):
    day += read({1})
    it = read(3)
    if it == 0:
        amt = 45000
    elif it == 1:
        amt = 0 - 12000
    else:
        amt = 0 - read({2})
    bal += amt
    data += "| 2026-" + two(mon) + "-" + two(day) + " | " + N[it] + " | " + num(amt, 6) + " | " + num(bal, 7) + " |\\n"
`,
    enc:`def put(p, v, w):
    for i in range(w):
        p.append(v >> (w - 1 - i) & 1)
def num(d, a, b):
    v = 0
    for i in range(a, b):
        if 3 <= d[i] <= 12:
            v = v * 10 + d[i] - 3
    return v
pack = [[]]
for d in data:
    p = []
    put(p, num(d, 93, 95), 4)
    a = num(d, 110, 116)
    if d[110] == 2 or d[111] == 2 or d[112] == 2 or d[113] == 2 or d[114] == 2 or d[115] == 2:
        a = 0 - a
    put(p, num(d, 119, 126) - a, {0})
    day = 1
    for r in range(22):
        s = 86 + 43 * r
        put(p, num(d, s + 10, s + 12) - day, {1})
        day = num(d, s + 10, s + 12)
        c = d[s + 15]
        e = d[s + 16]
        it = 4
        if c == 20:
            it = 5
            if e == 21:
                it = 0
            elif e == 28:
                it = 3
        elif c == 19:
            it = 1
        elif c == 16:
            it = 2
        put(p, it, 3)
        if it > 1:
            put(p, num(d, s + 24, s + 30), {2})
    pack.append(p)
` },

  { id:'e1-5', from:'1-5', name:'小行星的探勘路線', en:'The Asteroid Survey Route', limit:1000000,
    hint:{ zh:'① 表有多大？要幾個 bits 存？\n② 從 1 開始照著數字順序走一遍：走到盡頭時，往哪邊轉？\n③ 最大的數字有幾位？',
           en:'① How big is the grid? How many bits does that take?\n② Follow the numbers from 1 upward: when the path hits an end, which way does it turn?\n③ How many digits does the biggest number have?' },
    stars:[1155, 1121, 1107],
    blanks:[
      { answer:'5', int:[1, 32], tries:['4', '5', '6', '8', '16'] },
      { answer:'0 - dy, dx', options:['0 - dy, dx', 'dy, 0 - dx', 'dx, dy'] },
      { answer:'2 + (n * n > 99)', options:['2 + (n * n > 99)', '2', '3'] },
    ],
    dec:`n = read({0})
g = [0] * (n * n)
x = 0
y = 0
dx = 1
dy = 0
for k in range(1, n * n + 1):
    g[y * n + x] = k
    nx = x + dx
    ny = y + dy
    if nx < 0 or nx >= n or ny < 0 or ny >= n or g[ny * n + nx]:
        dx, dy = {1}
    x += dx
    y += dy
w = {2}
data = []
for y in range(n):
    for x in range(n):
        v = g[y * n + x]
        q = 10 ** (w - 1)
        data.append(1)
        for i in range(w):
            data.append(v // q % 10 + 2 if v >= q else 1)
            q //= 10
    data.append(0)
`,
    enc:`def put(p, v, w):
    for i in range(w):
        p.append(v >> (w - 1 - i) & 1)
pack = [[]]
for d in data:
    p = []
    n = 0
    for c in d:
        if c == 0:
            n += 1
    put(p, n, {0})
    pack.append(p)
` },

  { id:'e1-6', from:'1-6', name:'培養皿觀察簿', en:'Petri Dish Notebook', limit:25000000,
    hint:{ zh:'培養皿多大？一開始有幾個活細胞，各在哪裡？一共記了幾張？這些數字最大是多少？\n前後兩張比一比：一個格子什麼時候會變活，什麼時候會死掉？',
           en:'How big is the dish? How many live cells at the start, and where? How many snapshots? How big do these numbers get?\nCompare two snapshots in a row: when does a cell come alive, and when does it die?' },
    stars:[2536, 2524, 2342],
    blanks:[
      { answer:'6', int:[1, 32], tries:['5', '6', '7'] },
      { answer:'8', int:[1, 32], tries:['7', '8', '10'] },
      { answer:'1 if c == 3 or c == 2 and b[y * W + x] else 0', options:['1 if c == 3 or c == 2 and b[y * W + x] else 0', '1 if c == 3 else 0', '1 if c == 2 or c == 3 else 0'] },
    ],
    dec:`data = []
W = read({0})
H = read({0})
b = [0] * (W * H)
for i in range(read(6)):
    b[read({0}) * W + read({0})] = 1
for g in range(read({1})):
    for y in range(H):
        for x in range(W):
            data.append(b[y * W + x])
        data.append(2)
    data.append(2)
    n = [0] * (W * H)
    for y in range(H):
        for x in range(W):
            c = 0
            for dy in range(3):
                for dx in range(3):
                    u = x + dx - 1
                    v = y + dy - 1
                    if 0 <= u < W and 0 <= v < H:
                        c += b[v * W + u]
            c -= b[y * W + x]
            n[y * W + x] = {2}
    b = n
`,
    enc:`def put(p, v, w):
    for i in range(w):
        p.append(v >> (w - 1 - i) & 1)
pack = [[]]
for d in data:
    p = []
    W = 0
    while d[W] != 2:
        W += 1
    j = 0
    while d[j] != 2 or d[j + 1] != 2:
        j += 1
    F = j + 2
    H = (F - 1) // (W + 1)
    cells = []
    for y in range(H):
        for x in range(W):
            if d[y * (W + 1) + x] == 1:
                cells.append(y)
                cells.append(x)
    put(p, W, {0})
    put(p, H, {0})
    put(p, len(cells) // 2, 6)
    for v in cells:
        put(p, v, {0})
    put(p, len(d) // F, {1})
    pack.append(p)
` },

  { id:'e1-7', from:'1-7', name:'巡天紀錄', en:'The Sky Survey Log', limit:2000000,
    hint:{ zh:'望遠鏡一晚上的紀錄，每行一顆小行星。\n① 一晚最多記了幾筆？兩筆之間最久隔幾秒？\n② 大小最小、最大各是多少？中間差多少，要幾個 bits 存？',
           en:'A night of telescope logs, one asteroid per line.\n① At most how many entries in a night? At most how many seconds between two?\n② What are the smallest and largest sizes? How many bits does the gap between them need?' },
    stars:[8181, 7771, 7569],
    blanks:[
      { answer:'6', int:[1, 32], tries:['5', '6', '7', '8'] },
      { answer:'6', int:[1, 32], tries:['5', '6', '7', '8'] },
      { answer:'7', int:[1, 32], tries:['6', '7', '8'] },
    ],
    dec:`data = []
H = "0123456789abcdef"
A = ["Aquarius", "Aries", "Cancer", "Capricornus", "Cetus", "Gemini", "Leo", "Libra", "Ophiuchus", "Orion", "Pisces", "Sagittarius", "Scorpius", "Sextans", "Taurus", "Virgo"]
def two(v):
    data.append(H[v // 10] + H[v % 10])
def step(x):
    x ^= x << 13 & 4294967295
    x ^= x >> 17
    x ^= x << 5 & 4294967295
    return x
x = read(32)
h = read(5)
t = h * 3600
two(h)
data.append(":00:00 telescope on, id generator xorshift32\\n")
for u in range(read({0})):
    t += read({1})
    two(t // 3600)
    data.append(":")
    two(t // 60 % 60)
    data.append(":")
    two(t % 60)
    data.append(" ")
    s = A[read(4)]
    data.append(s)
    for i in range(13 - len(s)):
        data.append(" ")
    data.append("mag ")
    two(12 + read(4))
    data.append("  ")
    two(10 + read({2}))
    data.append(" m  id ")
    k = 0
    for w in range(4):
        for j in range(8):
            d = x >> 28 - 4 * j & 15
            if k == 12:
                d = 4
            if k == 16:
                d = 8 + d % 4
            data.append(H[d])
            if k % 4 == 3 and 6 < k < 20:
                data.append("-")
            k += 1
        x = step(x)
    data.append("\\n")
`,
    enc:`def put(p, v, w):
    for i in range(w):
        p.append(v >> (w - 1 - i) & 1)
S = "\\n ,-0123456789:ACGLOPSTVabcdefghilmnopqrstux"
A = ["Aquarius", "Aries", "Cancer", "Capricornus", "Cetus", "Gemini", "Leo", "Libra", "Ophiuchus", "Orion", "Pisces", "Sagittarius", "Scorpius", "Sextans", "Taurus", "Virgo"]
def num(d, i, n):
    v = 0
    for k in range(n):
        v = v * 10 + d[i + k] - 4
    return v
def hexd(c):
    if c < 14:
        return c - 4
    return c - 14
def sec(d, i):
    return num(d, i, 2) * 3600 + num(d, i + 3, 2) * 60 + num(d, i + 6, 2)
pack = [[]]
for d in data:
    p = []
    n = (len(d) - 47) // 76
    h = num(d, 0, 2)
    x = 0
    for j in range(8):
        x = x * 16 + hexd(d[86 + j])
    put(p, x, 32)
    put(p, h, 5)
    put(p, n, {0})
    prev = h * 3600
    for u in range(n):
        r = 47 + 76 * u
        t = sec(d, r)
        put(p, t - prev, {1})
        prev = t
        for k in range(16):
            if A[k][0] == S[d[r + 9]] and A[k][1] == S[d[r + 10]] and A[k][2] == S[d[r + 11]]:
                put(p, k, 4)
        put(p, num(d, r + 26, 2) - 12, 4)
        put(p, num(d, r + 30, 2) - 10, {2})
    pack.append(p)
` },

  { id:'e1-8', from:'1-8', name:'等不完的下載', en:'The Endless Download', limit:2000000,
    hint:{ zh:'下載紀錄第一行有一個時間，一天有多少秒？\n① 開始的時間要用幾個 bits 存？\n② 最大的檔案是幾 KB？相鄰兩行最多差幾秒？',
           en:'The first line carries a time of day. How many seconds are in a day?\n① How many bits does the start time need?\n② What is the largest file, in KB? What is the biggest gap between neighbouring lines, in seconds?' },
    stars:[6441, 5699, 4963],
    blanks:[
      { answer:'17', int:[1, 32], tries:['16', '17', '18', '20'] },
      { answer:'14', int:[1, 32], tries:['13', '14', '15', '16'] },
      { answer:'2', int:[1, 32], tries:['1', '2', '3', '4'] },
    ],
    dec:`data = []
D = "0123456789"
def two(v):
    data.append(D[v // 10] + D[v % 10])
def clock():
    data.append("2026-03-14 ")
    two(t // 3600)
    data.append(":")
    two(t // 60 % 60)
    data.append(":")
    two(t % 60)
def num(v, w):
    s = ""
    while v:
        s = D[v % 10] + s
        v //= 10
    while len(s) < w:
        s = " " + s
    data.append(s)
t = read({0})
for k in range(1, read(5) + 1):
    name = "pkg-" + D[k // 10] + D[k % 10]
    clock()
    data.append(" INFO  start " + name + " (")
    num(read({1}), 1)
    data.append(" KB)\\n")
    r = read(4) if read(1) else 0
    p = 1
    while p <= 10:
        t += read({2})
        clock()
        data.append(" INFO  " + name + " [")
        for i in range(10):
            data.append("#" if i < p else "-")
        data.append("] ")
        num(p * 10, 3)
        data.append("%\\n")
        if p == r:
            t += read({2})
            clock()
            data.append(" WARN  retry " + name + "\\n")
            r = 0
            p = 0
        p += 1
    clock()
    data.append(" INFO  done " + name + "\\n")
    t += 5 + read(6)
`,
    enc:`def put(p, v, w):
    for i in range(w):
        p.append(v >> (w - 1 - i) & 1)
S = "\\n #%()-0123456789:ABFIKNORW[]adegknoprsty"
def num(d, i, n):
    v = 0
    for k in range(n):
        v = v * 10 + d[i + k] - 7
    return v
pack = [[]]
for d in data:
    p = []
    L = []
    i = 0
    while i < len(d):
        L.append(i)
        while d[i] != 0:
            i += 1
        i += 1
    T = []
    K = []
    for a in L:
        T.append(num(d, a + 11, 2) * 3600 + num(d, a + 14, 2) * 60 + num(d, a + 17, 2))
        K.append(S[d[a + 26]])
    n = 0
    for k in K:
        if k == "s":
            n += 1
    put(p, T[0], {0})
    put(p, n, 5)
    a = 0
    while a < len(L):
        i = L[a] + 40
        v = 0
        while d[i] != 1:
            v = v * 10 + d[i] - 7
            i += 1
        put(p, v, {1})
        b = a + 1
        r = 0
        while K[b] != "d":
            if K[b] == "r":
                r = b - a - 1
            b += 1
        if r:
            put(p, 1, 1)
            put(p, r, 4)
        else:
            put(p, 0, 1)
        for c in range(a + 1, b):
            put(p, T[c] - T[c - 1], {2})
        if b + 1 < len(L):
            put(p, T[b + 1] - T[b] - 5, 6)
        else:
            put(p, 0, 6)
        a = b + 1
    pack.append(p)
` },

  { id:'e1-9', from:'1-9', name:'圓周率背誦大賽', en:'The Pi Recitation Contest', limit:400000,
    hint:{ zh:'這串數字大概在哪裡看過？有什麼公式能一直算出它的下一位？\n多算幾位，才能保證前 1000 位沒有被截尾影響？',
           en:'Where have you seen this string of digits? Is there a formula that keeps producing the next digit?\nHow many extra digits do you compute so truncation cannot touch the first 1000?' },
    stars:[534, 534, 532],
    blanks:[
      { answer:'16 * f(5) - 4 * f(239)', options:['16 * f(5) - 4 * f(239)', '4 * f(1)', '4 * f(2) + 4 * f(3)'] },
      { answer:'1010', int:[1, 4000], tries:['1000', '1010', '1100', '2000'] },
    ],
    dec:`data = []
p = 10 ** {1}
def f(x):
    t = p // x
    s = t
    k = 1
    while t:
        t //= x * x
        k += 2
        s += t // k * (2 - k % 4)
    return s
n = {0}
data.append(n // p)
data.append(10)
for i in range(999):
    p //= 10
    data.append(n // p % 10)
`,
    enc:`pack = [[], []]
` },

  { id:'e1-10', from:'1-10', name:'來路不明的訊號', en:'A Signal from Nowhere', limit:1000000,
    hint:{ zh:'數數看，這串訊號裡一共出現了幾種不同的符號？\n每個符號至少要幾個 bits，才分得出這麼多種？',
           en:'Count them: how many different symbols appear in this signal?\nHow many bits does each symbol need to tell that many apart?' },
    stars:[9866, 7464, 6264],
    blanks:[
      { answer:'5', int:[1, 32], tries:['4', '5', '6', '8'] },
    ],
    dec:`data = []
for i in range(1200):
    data.append(read({0}))
`,
    enc:`def put(p, v, w):
    for i in range(w):
        p.append(v >> (w - 1 - i) & 1)
pack = []
for c in data:
    put(pack, c, {0})
` },

  { id:'e1-11', from:'1-11', name:'生日快樂', en:'Happy Birthday', limit:1000000,
    hint:{ zh:'一年一年往下看，什麼在變，什麼不變？\n① 最久排了幾年？要幾個 bits 存？起始年份又要幾個 bits？\n② 隔一年，年份和歲數各變了多少？',
           en:'Read it year by year: what changes, and what stays the same?\n① How many years does it run at most? How many bits? And for the first year?\n② From one year to the next, how much do the year and the age change?' },
    stars:[1415, 1398, 1390],
    blanks:[
      { answer:'6', int:[1, 32], tries:['5', '6', '7', '8'] },
      { answer:'11', int:[1, 32], tries:['10', '11', '12', '16'] },
      { answer:'f[4] + i', options:['f[4] + i', 'f[4]', 'i', 'f[4] * i'] },
    ],
    dec:`def two(v):
    data.append(v // 10 + 3)
    data.append(v % 10 + 3)
data = []
n = read({0})
y = read({1})
fam = []
for i in range(read(2)):
    fam.append([read(4), read(5), read(5), read(5), read(6)])
for i in range(n):
    for f in fam:
        two((y + i) // 100)
        two((y + i) % 100)
        data.append("-")
        two(f[0])
        data.append("-")
        two(f[1])
        data.append(" ")
        data.append(f[2])
        data.append(f[3])
        data.append(" ")
        a = {2}
        if a > 9:
            data.append(a // 10 + 3)
        data.append(a % 10 + 3)
        data.append(" 歲生日快樂\\n")
`,
    enc:`def put(p, v, w):
    for i in range(w):
        p.append(v >> (w - 1 - i) & 1)
def num(d, i, n):
    v = 0
    for k in range(n):
        v = v * 10 + d[i + k] - 3
    return v
pack = [[]]
for d in data:
    p = []
    L = []
    i = 0
    while i < len(d):
        L.append(i)
        while d[i] != 0:
            i += 1
        i += 1
    y = num(d, 0, 4)
    k = 0
    while k < len(L) and num(d, L[k], 4) == y:
        k += 1
    put(p, len(L) // k, {0})
    put(p, y, {1})
    put(p, k, 2)
    for j in range(k):
        a = L[j]
        put(p, num(d, a + 5, 2), 4)
        put(p, num(d, a + 8, 2), 5)
        put(p, d[a + 11], 5)
        put(p, d[a + 12], 5)
        if d[a + 15] == 1:
            put(p, d[a + 14] - 3, 6)
        else:
            put(p, num(d, a + 14, 2), 6)
    pack.append(p)
` },

  { id:'e2-1', from:'2-1', name:'十個頻道的雜訊', en:'Static on Ten Channels', limit:1000000,
    hint:{ zh:'每個頻道的雜訊看起來亂七八糟，但仔細數一數，它到底用了幾種不同的字母？\n要分得清這幾種，每個字至少要幾個 bits？',
           en:'Each channel looks like pure noise, but count it: how many different letters does it really use?\nTo tell that many apart, how many bits does each letter need at least?' },
    stars:[41844, 41442, 31297],
    blanks:[
      { answer:'8', int:[1, 26], tries:['6', '8', '10', '16'] },
      { answer:'3', int:[1, 8], tries:['2', '3', '4'] },
    ],
    dec:`data = []
t = []
for i in range({0}):
    t.append(read(5))
for i in range(read(11)):
    data.append(t[read({1})])
`,
    enc:`def put(p, v, w):
    for i in range(w):
        p.append(v >> (w - 1 - i) & 1)
pack = [[]]
for d in data:
    p = []
    f = [0] * 26
    for x in d:
        f[x] = 1
    t = []
    m = [0] * 26
    for c in range(26):
        if f[c]:
            m[c] = len(t)
            t.append(c)
    for i in range({0}):
        put(p, t[i] if i < len(t) else 0, 5)
    put(p, len(d), 11)
    for x in d:
        put(p, m[x], {1})
    pack.append(p)
` },

  { id:'e2-2', from:'2-2', name:'郵件附件', en:'An Email Attachment', limit:3000000,
    hint:{ zh:'這串字是另一份東西換了一種寫法。還原以後一行一行看，有沒有跟前面一樣的地方？\n① 要往回看多遠，才找得到可以照抄的地方？② 一次抄得了多長？\n③ 每個字元要幾個 bits？',
           en:'This text is something else written another way. Once restored, read it line by line: does anything match what came before?\n① How far back do you look to find something to copy? ② How much can one copy cover?\n③ How many bits per character?' },
    stars:[32963, 28788, 14391],
    blanks:[
      { answer:'9', int:[1, 12], tries:['5', '6', '7', '9', '10', '12'] },
      { answer:'4', int:[1, 10], tries:['3', '4', '6'] },
      { answer:'7', int:[1, 12], tries:['6', '7', '8'] },
    ],
    dec:`txt = []
n = read(11)
while len(txt) < n:
    if read(1):
        b = read({0}) + 1
        copy(txt, b, read({1}) + 3)
    else:
        txt.append(read({2}))
data = []
for i in range(0, n, 3):
    v = txt[i] * 65536 + txt[i + 1] * 256 + txt[i + 2]
    for k in range(4):
        data.append("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"[v >> 18])
        v = v % 262144 * 64
`,
    enc:`def put(p, v, w):
    for i in range(w):
        p.append(v >> (w - 1 - i) & 1)
pack = [[]]
for d in data:
    t = []
    for i in range(0, len(d), 4):
        v = 0
        for k in range(4):
            s = d[i + k]
            v = v * 64 + (s - 12 if s > 11 else (s + 50 if s > 1 else s + 62))
        t.append(v >> 16)
        t.append(v >> 8 & 255)
        t.append(v & 255)
    n = len(t)
    p = []
    put(p, n, 11)
    head = [0] * 2097152
    mx = (1 << {1}) + 2
    i = 0
    while i < n:
        k = 0
        b = 0
        if i + 2 < n:
            j = head[(t[i] * 128 + t[i + 1]) * 128 + t[i + 2]]
            if j and i - j < (1 << {0}):
                b = i - j + 1
                while i + k < n and k < mx and t[i + k - b] == t[i + k]:
                    k += 1
        adv = 1
        if k > 2 and k * ({2} + 1) > 1 + {0} + {1}:
            put(p, 1, 1)
            put(p, b - 1, {0})
            put(p, k - 3, {1})
            adv = k
        else:
            put(p, 0, 1)
            put(p, t[i], {2})
        for q in range(i, i + adv):
            if q + 2 < n:
                head[(t[q] * 128 + t[q + 1]) * 128 + t[q + 2]] = q + 1
        i += adv
    pack.append(p)
` },

  { id:'e2-3', from:'2-3', name:'家鄉的招牌', en:'Signs from Home', limit:1000000,
    hint:{ zh:'放大來看招牌：① 最小的一塊有多寬？\n② 一整行裡，同樣的顏色最多連著幾塊？要幾個 bits 才數得下？',
           en:'Look closely at the signs: ① how wide is the smallest block?\n② In one row, how many blocks of the same colour can sit side by side? How many bits to count that high?' },
    stars:[5523, 4889, 3623],
    blanks:[
      { answer:'3', int:[1, 9], tries:['1', '2', '3', '6'] },
      { answer:'5', int:[1, 12], tries:['4', '5', '6', '7', '8'] },
    ],
    dec:`data = []
n = read({1})
for r in range(18):
    x = 0
    c = 1
    while x < n:
        k = read({1})
        x += k
        for i in range(k * {0}):
            data.append(c)
        c = 3 - c
    data.append(0)
`,
    enc:`def put(p, v, w):
    for i in range(w):
        p.append(v >> (w - 1 - i) & 1)
pack = [[]]
for d in data:
    p = []
    w = 0
    while d[w] != 0:
        w += 1
    put(p, w // {0}, {1})
    i = 0
    while i < len(d):
        x = 0
        c = 1
        while x < w:
            k = 0
            while x + k < w and d[i + x + k] == c:
                k += 1
            put(p, k // {0}, {1})
            x += k
            c = 3 - c
        i += w + 1
    pack.append(p)
` },

  { id:'e2-4', from:'2-4', name:'各區的小行星數量', en:'Asteroid Counts by Zone', limit:2000000,
    hint:{ zh:'① 最大的數字是多少？要用幾個 bits 才存得下？\n② 把數字拆回一位一位的時候，每一位該怎麼取？',
           en:'① What is the largest number? How many bits does it need?\n② When you split a number back into digits, how do you pick each one?' },
    stars:[10508, 9508, 9008],
    blanks:[
      { answer:'17', int:[1, 32], tries:['16', '17', '18', '20'] },
      { answer:'v // d % 10 + 1', options:['v // d % 10 + 1', 'v // d + 1', 'v % d + 1', 'v % 10 + 1'] },
    ],
    dec:`data = []
for i in range(read(8)):
    v = read({0})
    d = 1
    while d * 10 <= v:
        d *= 10
    if len(data):
        data.append(0)
    while d:
        data.append({1})
        d //= 10
`,
    enc:`def put(p, v, w):
    for i in range(w):
        p.append(v >> (w - 1 - i) & 1)
pack = [[]]
for d in data:
    p = []
    ns = []
    v = 0
    for c in d:
        if c == 0:
            ns.append(v)
            v = 0
        else:
            v = v * 10 + c - 1
    ns.append(v)
    put(p, len(ns), 8)
    for v in ns:
        put(p, v, {0})
    pack.append(p)
` },

  { id:'e2-5', from:'2-5', name:'每日回報', en:'Daily Reports', limit:3000000,
    hint:{ zh:'每個字母出現的次數一樣多嗎？\n① 最少見的字母，碼會有多長？要幾個 bits 才寫得下這個長度？\n② 一份回報最多幾個字？要幾個 bits 才存得下這個字數？\n③ 一次讀一個碼，該用哪個函式庫？',
           en:'Does every letter appear equally often?\n① How long does the rarest letter\'s code get? How many bits to write that length?\n② How many symbols can one report hold? How many bits does that count need?\n③ Which library function reads one code?' },
    stars:[13717, 13553, 13387],
    blanks:[
      { answer:'4', int:[1, 8], tries:['3', '4', '5', '8', '12'] },
      { answer:'10', int:[1, 16], tries:['9', '10', '11', '12'] },
      { answer:'huffman(c, s)', options:['huffman(c, s)', 'gamma()', 'rice(4)', 'read(5)'] },
    ],
    dec:`data = []
L = [0] * 40
for i in range(40):
    L[i] = read({0})
c = [0] * 16
s = []
for l in range(1, 16):
    for i in range(40):
        if L[i] == l:
            s.append(i)
            c[l] += 1
for k in range(read({1})):
    data.append({2})
`,
    enc:`def put(p, v, w):
    for i in range(w):
        p.append(v >> (w - 1 - i) & 1)
f = [0] * 40
for d in data:
    for x in d:
        f[x] += 1
w = [0] * 79
alive = [0] * 79
par = [0] * 79
for i in range(40):
    w[i] = f[i]
    alive[i] = 1
for m in range(40, 79):
    a = 99
    for i in range(m):
        if alive[i] and (a == 99 or w[i] < w[a]):
            a = i
    alive[a] = 0
    b = 99
    for i in range(m):
        if alive[i] and (b == 99 or w[i] < w[b]):
            b = i
    alive[b] = 0
    w[m] = w[a] + w[b]
    par[a] = m
    par[b] = m
    alive[m] = 1
L = [0] * 40
for i in range(40):
    j = i
    while j != 78:
        j = par[j]
        L[i] += 1
code = [0] * 40
fc = 0
for l in range(1, 16):
    for i in range(40):
        if L[i] == l:
            code[i] = fc
            fc += 1
    fc *= 2
t = []
for i in range(40):
    put(t, L[i], {0})
pack = [t]
for d in data:
    p = []
    put(p, len(d), {1})
    for x in d:
        put(p, code[x], L[x])
    pack.append(p)
` },

  { id:'e2-6', from:'2-6', name:'寫給學校的專欄', en:'A Column for Schools', limit:3000000,
    hint:{ zh:'每個字出現的次數一樣多嗎？\n① 如果幫最常出現的字另外做一張短名單，名單要多大才划算？\n② 沒上名單的字，要幾個 bits 才分得出 428 種字？',
           en:'Does every character appear equally often?\n① If the commonest characters get their own short list, how big should it be to pay off?\n② For the rest, how many bits tell 428 kinds apart?' },
    stars:[54487, 47080, 41251],
    blanks:[
      { answer:'5', int:[1, 9], tries:['3', '4', '5', '6', '7'] },
      { answer:'9', int:[1, 16], tries:['8', '9', '10', '12'] },
      { answer:'11', int:[1, 16], tries:['10', '11', '12'] },
    ],
    dec:`data = []
t = []
for i in range(1 << {0}):
    t.append(read({1}))
for i in range(read({2})):
    if read(1):
        data.append(t[read({0})])
    else:
        data.append(read({1}))
`,
    enc:`def put(p, v, w):
    for i in range(w):
        p.append(v >> (w - 1 - i) & 1)
f = [0] * 429
for d in data:
    for x in d:
        f[x] += 1
used = [0] * 429
pos = [0] * 429
t = []
for j in range(1 << {0}):
    b = 428
    for i in range(428):
        if used[i] == 0 and f[i] > f[b]:
            b = i
    used[b] = 1
    pos[b] = j
    put(t, b, {1})
pack = [t]
for d in data:
    p = []
    put(p, len(d), {2})
    for x in d:
        if used[x]:
            put(p, 1, 1)
            put(p, pos[x], {0})
        else:
            put(p, 0, 1)
            put(p, x, {1})
    pack.append(p)
` },

  { id:'e2-7', from:'2-7', name:'小行星上的地震儀', en:'The Seismometer on the Asteroid', limit:3000000,
    hint:{ zh:'E 和 . 各出現多少次？\n① 兩個 E 之間，平常隔幾個點？每個間隔要用多長的碼，才不會太浪費？',
           en:'How often does E appear, and how often does . appear?\n① How many dots usually sit between two Es? How long a code per gap keeps the waste down?' },
    stars:[26276, 17369, 12940],
    blanks:[
      { answer:'5', int:[0, 12], tries:['2', '3', '4', '5', '6', '7', '8'] },
      { answer:'10', int:[1, 16], tries:['9', '10', '11'] },
    ],
    dec:`data = []
for i in range(read({1})):
    data.append('.' * rice({0}) + 'E')
`,
    enc:`def put(p, v, w):
    for i in range(w):
        p.append(v >> (w - 1 - i) & 1)
pack = [[]]
for d in data:
    p = []
    g = 0
    gs = []
    for x in d:
        if x:
            gs.append(g)
            g = 0
        else:
            g += 1
    put(p, len(gs), {1})
    for g in gs:
        for i in range(g >> {0}):
            p.append(1)
        p.append(0)
        put(p, g, {0})
    pack.append(p)
` },

  { id:'e2-8', from:'2-8', name:'小行星在視野裡停留了幾秒', en:'How Long Each Asteroid Stayed in View', limit:1000000,
    hint:{ zh:'每顆小行星停留的秒數，一行一個。\n① 一份資料最多有幾行？\n② 這些秒數大多落在哪裡？小的和大的各佔多少？',
           en:'The seconds each asteroid stayed in view, one per line.\n① How many lines can one file have?\n② Where do most of the numbers fall? How common are the small ones and the big ones?' },
    stars:[8618, 6489, 6107],
    blanks:[
      { answer:'9', int:[1, 16], tries:['8', '9', '10', '12'] },
      { answer:'2', int:[0, 8], tries:['0', '1', '2', '3'] },
    ],
    dec:`data = []
p = [0]
def inp(w):
    v = 0
    for i in range(w):
        v = v * 2 + pack[p[0]]
        p[0] += 1
    return v
def pr(x):
    if x > 9:
        pr(x // 10)
    data.append(x % 10 + 1)
for i in range(inp({0})):
    q = 0
    while inp(1):
        q += 1
    if i:
        data.append(0)
    pr((q << {1}) + inp({1}) + 1)
`,
    enc:`def put(p, v, w):
    for i in range(w):
        p.append(v >> (w - 1 - i) & 1)
vs = []
for d in data:
    v = []
    x = 0
    for c in d:
        if c == 0:
            v.append(x)
            x = 0
        else:
            x = x * 10 + c - 1
    v.append(x)
    vs.append(v)
pack = [[]]
for v in vs:
    p = []
    put(p, len(v), {0})
    for x in v:
        x -= 1
        for i in range(x >> {1}):
            p.append(1)
        p.append(0)
        put(p, x & ((1 << {1}) - 1), {1})
    pack.append(p)
` },

  { id:'e2-9', from:'2-9', name:'小行星的照片索引', en:'The Asteroid Photo Index', limit:1000000,
    hint:{ zh:'每一行是一顆小行星的名字，後面接它出現在哪幾頁。\n① 名字裡的字母有幾種？\n② 一行裡的頁碼由小排到大，相鄰兩個差多少？第一個頁碼最大是多少？',
           en:'Each line is an asteroid name followed by the pages it appears on.\n① How many different letters appear in the names?\n② Within a line the pages go up. How far apart are neighbours? How large can the first page be?' },
    stars:[12448, 9394, 8643],
    blanks:[
      { answer:'5', int:[1, 16], tries:['4', '5', '6', '8'] },
      { answer:'4', int:[0, 8], tries:['2', '3', '4', '5', '6'] },
      { answer:'6', int:[1, 16], tries:['5', '6', '7', '9'] },
    ],
    dec:`data = []
p = [0]
def inp(w):
    v = 0
    for i in range(w):
        v = v * 2 + pack[p[0]]
        p[0] += 1
    return v
def pr(x):
    if x > 9:
        pr(x // 10)
    data.append(x % 10 + 3)
while p[0] < len(pack):
    if p[0]:
        data.append(0)
    for j in range(inp(4)):
        c = inp({0})
        if j:
            data.append(39 + c)
        else:
            data.append(13 + c)
    data.append(1)
    v = inp({2})
    for j in range(inp(4)):
        if j:
            data.append(2)
            data.append(1)
            v += inp({1}) + 1
            while inp(1):
                v += 1 << {1}
        pr(v)
`,
    enc:`def put(p, v, w):
    for i in range(w):
        p.append(v >> (w - 1 - i) & 1)
pack = [[]]
for d in data:
    p = []
    lines = []
    cur = []
    for c in d:
        if c == 0:
            lines.append(cur)
            cur = []
        else:
            cur.append(c)
    lines.append(cur)
    for ln in lines:
        nm = []
        nums = []
        x = -1
        i = 0
        while ln[i] != 1:
            nm.append(ln[i])
            i += 1
        i += 1
        while i < len(ln):
            if ln[i] == 2:
                nums.append(x)
                x = -1
                i += 1
            else:
                if x < 0:
                    x = 0
                x = x * 10 + ln[i] - 3
            i += 1
        nums.append(x)
        put(p, len(nm), 4)
        for j in range(len(nm)):
            if j:
                put(p, nm[j] - 39, {0})
            else:
                put(p, nm[j] - 13, {0})
        put(p, nums[0], {2})
        put(p, len(nums), 4)
        for j in range(1, len(nums)):
            g = nums[j] - nums[j - 1] - 1
            put(p, g & ((1 << {1}) - 1), {1})
            for t in range(g >> {1}):
                p.append(1)
            p.append(0)
    pack.append(p)
` },

  { id:'e2-10', from:'2-10', name:'第二天的下載', en:"The Next Day's Downloads", limit:1000000,
    hint:{ zh:'一份記錄就是好幾個套件的下載過程，每個套件的大小不同，行與行之間隔了幾秒也不同。\n① 最大的套件有多大？\n② 同一個套件裡，兩行之間最久隔多少秒？\n③ 兩個套件之間最久隔多少秒？',
           en:'Each log is several packages downloading; every package has its own size, and the seconds between lines vary.\n① How big is the biggest package?\n② Inside one package, what is the longest wait between two lines?\n③ Between two packages?' },
    stars:[3706, 3578, 3444],
    blanks:[
      { answer:'14', int:[1, 24], tries:['12', '13', '14', '16'] },
      { answer:'5', int:[1, 12], tries:['4', '5', '6', '8'] },
      { answer:'8', int:[1, 16], tries:['7', '8', '9', '12'] },
    ],
    dec:`data = []
def d(x):
    data.append(7 + x // 10)
    data.append(7 + x % 10)
def L(s):
    data.append("2026-")
    d(M)
    data.append(6)
    d(D)
    data.append(1)
    d(t // 3600)
    data.append(":")
    d(t // 60 % 60)
    data.append(":")
    d(t % 60)
    data.append(1)
    data.append(s)
    data.append("pkg-")
    d(k)
def pr(x):
    if x > 9:
        pr(x // 10)
    data.append(7 + x % 10)
M = read(4)
D = read(5)
t = read(17)
for k in range(1, read(5) + 1):
    S = read({0})
    f = read(4)
    L("INFO  start ")
    data.append(" (")
    pr(S)
    data.append(" KB)")
    data.append(0)
    q = 1
    w = 0
    while q < 11:
        if read(1):
            t += read({1}) + 1
        if w:
            L("WARN  retry ")
            w = 0
            q = 1
        else:
            L("INFO  ")
            data.append(" [")
            for j in range(10):
                data.append(2 + 4 * (j >= q))
            data.append("] ")
            if q < 10:
                data.append(1)
            pr(q * 10)
            data.append("%")
            if q == f:
                w = 1
                f = 0
            else:
                q += 1
        data.append(0)
    L("INFO  done ")
    data.append(0)
    t += 5 + read({2})
`,
    enc:`def put(p, v, w):
    for i in range(w):
        p.append(v >> (w - 1 - i) & 1)
pack = [[]]
for d in data:
    ls = []
    cur = []
    for c in d:
        if c == 0:
            ls.append(cur)
            cur = []
        else:
            cur.append(c)
    n = len(ls)
    T = []
    for l in ls:
        T.append((l[11] - 7) * 36000 + (l[12] - 7) * 3600 + (l[14] - 7) * 600 + (l[15] - 7) * 60 + (l[17] - 7) * 10 + l[18] - 7)
    p = []
    put(p, (ls[0][5] - 7) * 10 + ls[0][6] - 7, 4)
    put(p, (ls[0][8] - 7) * 10 + ls[0][9] - 7, 5)
    put(p, T[0], 17)
    cnt = 0
    for l in ls:
        if l[26] == 38:
            cnt += 1
    put(p, cnt, 5)
    i = 0
    while i < n:
        l = ls[i]
        x = 0
        j = 0
        while l[j] != 4:
            j += 1
        j += 1
        while l[j] != 1:
            x = x * 10 + l[j] - 7
            j += 1
        put(p, x, {0})
        e = i + 1
        f = 0
        while ls[e][26] != 30:
            if ls[e][20] == 26:
                f = lastq
            elif ls[e][26] == 36:
                lastq = 0
                for c in ls[e]:
                    if c == 2:
                        lastq += 1
            e += 1
        put(p, f, 4)
        for r in range(i + 1, e):
            g = T[r] - T[r - 1]
            if g:
                p.append(1)
                put(p, g - 1, {1})
            else:
                p.append(0)
        if e + 1 < n:
            put(p, T[e + 1] - T[e] - 5, {2})
        else:
            put(p, 0, {2})
        i = e + 1
    pack.append(p)
` },

  { id:'e2-11', from:'2-11', name:'第七課講義', en:'Lesson 7 Handout', limit:2000000,
    hint:{ zh:'講義裡有沒有一模一樣的句子？\n① 一份講義最多幾個字？\n② 一樣的句子，通常隔多遠會再出現？③ 一次一樣的部分有多長？',
           en:'Does the handout contain sentences that are exactly the same?\n① How many characters can one handout have?\n② How far apart do matching sentences usually turn up? ③ How long is a match?' },
    stars:[16909, 12723, 10134],
    blanks:[
      { answer:'11', int:[1, 20], tries:['10', '11', '12', '14'] },
      { answer:'10', int:[1, 20], tries:['8', '10', '11', '12'] },
      { answer:'6', int:[1, 12], tries:['3', '4', '5', '6', '8'] },
    ],
    dec:`data = []
n = read({0})
while len(data) < n:
    if read(1):
        copy(data, read({1}), read({2}) + 3)
    else:
        data.append(read(6))
`,
    enc:`def put(p, v, w):
    for i in range(w):
        p.append(v >> (w - 1 - i) & 1)
pack = [[]]
for d in data:
    n = len(d)
    p = []
    put(p, n, {0})
    i = 0
    while i < n:
        bl = 0
        bd = 0
        j = 1
        while j <= i and j < (1 << {1}):
            if d[i - j] == d[i]:
                m = 0
                while m < (1 << {2}) + 2 and i + m < n and d[i + m] == d[i + m - j]:
                    m += 1
                if m > bl:
                    bl = m
                    bd = j
            j += 1
        if bl >= 3:
            p.append(1)
            put(p, bd, {1})
            put(p, bl - 3, {2})
            i += bl
        else:
            p.append(0)
            put(p, d[i], 6)
            i += 1
    pack.append(p)
` },

  { id:'e2-12', from:'2-12', name:'勇者的自動存檔', en:"The Hero's Autosaves", limit:1000000,
    hint:{ zh:'每一回合存一次檔。前後兩份比一比，哪裡變了？\n① 一回合最多損失多少血？② 一回合最多賺多少金幣？\n③ 一開始最高的血量是多少？',
           en:'The game saves once a turn. Compare two saves in a row: what changed?\n① At most how much HP is lost in a turn? ② At most how much gold is gained?\n③ What is the highest starting HP?' },
    stars:[3729, 3670, 3602],
    blanks:[
      { answer:'4', int:[1, 12], tries:['3', '4', '5', '7'] },
      { answer:'5', int:[1, 12], tries:['4', '5', '6', '8'] },
      { answer:'7', int:[1, 12], tries:['6', '7', '8', '10'] },
    ],
    dec:`data = []
def num(v):
    if v > 99:
        data.append(v // 100 + 5)
    if v > 9:
        data.append(v // 10 % 10 + 5)
    data.append(v % 10 + 5)
V = [0, read({2}), read(9), read(6), read(6)]
n = read(3) + 1
for i in range(30):
    V[0] += 1
    if i:
        a = read(1)
        if read(1):
            V[3 + a] += 1
        else:
            V[3 + a] -= 1
        if read(1):
            V[1] -= read({0})
        if read(1):
            V[2] += read({1})
        if read(1):
            n += 1
    data.append('{\\n  "turn": ')
    num(V[0])
    data.append(',\\n  "hp": ')
    num(V[1])
    data.append(',\\n  "gold": ')
    num(V[2])
    data.append(',\\n  "x": ')
    if V[3] < 0:
        data.append('-')
    num(abs(V[3]))
    data.append(',\\n  "y": ')
    if V[4] < 0:
        data.append('-')
    num(abs(V[4]))
    data.append(',\\n  "items": [\\n    "sword"')
    if n > 1:
        data.append(',\\n    "potion"')
    if n > 2:
        data.append(',\\n    "key"')
    if n > 3:
        data.append(',\\n    "map"')
    if n > 4:
        data.append(',\\n    "shield"')
    if n > 5:
        data.append(',\\n    "lamp"')
    if n > 6:
        data.append(',\\n    "rope"')
    data.append('\\n  ]\\n}\\n')
`,
    enc:`def put(p, v, w):
    for i in range(w):
        p.append(v >> (w - 1 - i) & 1)
pack = [[]]
for d in data:
    S = []
    cur = []
    for c in d:
        cur.append(c)
        if c == 38:
            S.append(cur)
            cur = []
    R = []
    for s in S:
        v = []
        x = 0
        neg = 0
        ins = 0
        q = 0
        for c in s:
            if c == 2:
                q += 1
            if c >= 5 and c <= 14:
                x = x * 10 + c - 5
                ins = 1
            elif c == 4:
                neg = 1
            elif ins:
                v.append(x * (1 - 2 * neg))
                x = 0
                neg = 0
                ins = 0
        v.append((q - 12) // 2)
        R.append(v)
    p = []
    put(p, R[0][1], {2})
    put(p, R[0][2], 9)
    put(p, R[0][3], 6)
    put(p, R[0][4], 6)
    put(p, R[0][5] - 1, 3)
    for i in range(1, len(R)):
        a = R[i]
        b = R[i - 1]
        ax = 0
        dl = a[3] - b[3]
        if dl == 0:
            ax = 1
            dl = a[4] - b[4]
        p.append(ax)
        if dl > 0:
            p.append(1)
        else:
            p.append(0)
        if a[1] < b[1]:
            p.append(1)
            put(p, b[1] - a[1], {0})
        else:
            p.append(0)
        if a[2] > b[2]:
            p.append(1)
            put(p, a[2] - b[2], {1})
        else:
            p.append(0)
        if a[5] > b[5]:
            p.append(1)
        else:
            p.append(0)
    pack.append(p)
` },

  { id:'e2-13', from:'2-13', name:'寄給船長的信', en:'Letters to the Captain', limit:2000000,
    hint:{ zh:'四封信是同一個人寫的，打開來看：哪些段落每一封都長得一樣？\n① 重複的段落，離上一次出現最遠有多少個字？\n② 最長的一段重複有多長？',
           en:'The four letters were written by the same person. Open them: which paragraphs look the same in every one?\n① How far back can a repeated passage be?\n② How long is the longest repeat?' },
    stars:[16901, 12643, 12438],
    blanks:[
      { answer:'10', int:[1, 20], tries:['9', '10', '11', '12'] },
      { answer:'6', int:[1, 12], tries:['4', '5', '6', '7', '8'] },
    ],
    dec:`data = []
S = '\\t eatosnilrh.wdympufb\\ncg,kIvTA\\rW:SxD8312qjROGLYCJ6NP0K'
C = [0, 0, 0, 2, 6, 4, 12, 3, 4, 7, 4, 12]
b = []
for z in range(2):
    m = len(b)
    c = huffman(C, S)
    while c != '\\r':
        if c == '\\t':
            copy(b, read({0}), read({1}) + 4)
        else:
            b.append(c)
        c = huffman(C, S)
for j in range(m, len(b)):
    data.append(b[j])
`,
    enc:`def put(p, v, w):
    for i in range(w):
        p.append(v >> (w - 1 - i) & 1)
SY = '\\n ,.012368:ACDGIJKLNOPRSTWYabcdefghijklmnopqrstuvwxy'
S = '\\t eatosnilrh.wdympufb\\ncg,kIvTA\\rW:SxD8312qjROGLYCJ6NP0K'
C = [0, 0, 0, 2, 6, 4, 12, 3, 4, 7, 4, 12]
PRE = 'Dear Wei,\\n\\nDay 1 out here. \\n\\nShip report, the way you asked for it:\\nReactor: steady\\nOxygen: \\nGreenhouse: the sweet potatoes are taking over the \\nLink: clear\\n\\nSay hello to everyone at the lab, and tell them we still read every message they send. Write back when you can.\\n\\nYour friend,\\nTom\\nComms, Albatross\\n'
cv = []
cl = []
first = 0
for L in range(1, len(C)):
    for j in range(C[L]):
        cv.append(first + j)
        cl.append(L)
    first = (first + C[L]) * 2
def emit(p, ch):
    for k in range(len(S)):
        if S[k] == ch:
            put(p, cv[k], cl[k])
def lz(p, hist, s):
    t = hist + s
    h = len(hist)
    n = len(s)
    i = 0
    while i < n:
        q = h + i
        bl = 0
        bd = 0
        j = 1
        while j <= q and j < (1 << {0}):
            if t[q - j] == t[q]:
                m = 0
                while m < (1 << {1}) + 3 and i + m < n and t[q + m] == t[q + m - j]:
                    m += 1
                if m > bl:
                    bl = m
                    bd = j
            j += 1
        if bl >= 4:
            emit(p, '\\t')
            put(p, bd, {0})
            put(p, bl - 4, {1})
            i += bl
        else:
            emit(p, SY[t[q]])
            i += 1
    emit(p, '\\r')
pre = []
for ch in PRE:
    for k in range(len(SY)):
        if SY[k] == ch:
            pre.append(k)
sh = []
lz(sh, [], pre)
pack = [sh]
for d in data:
    p = []
    lz(p, pre, d)
    pack.append(p)
` },

  { id:'e2-14', from:'2-14', name:'感測器自我檢查', en:'Sensor Self-Tests', limit:6000000,
    hint:{ zh:'每條線檢查兩千個零件，F 是不良、P 是合格。F 出現在哪些位置？\n① 有沒有每隔固定幾個就重來一次？隔幾個？② 每一輪裡，F 集中在哪一段？',
           en:'Each line checks two thousand parts: F is a failure, P a pass. Where do the Fs turn up?\n① Does something start over every fixed number of parts? How many? ② Within a round, where do the Fs bunch up?' },
    stars:[3265, 2739, 2423],
    blanks:[
      { answer:'100', int:[1, 2000], tries:['50', '100', '200'] },
      { answer:'8', int:[1, 200], tries:['4', '8', '16', '32'] },
    ],
    dec:`data = []
pack = pack + [0] * 40
low = 0
high = 0
code = 0
q = 0
c = [1, 1, 1, 1]
for i in range(2000):
    while low ^ high < 2147483648:
        low = low * 2 % 4294967296
        high = high * 2 % 4294967296 + 1
        code = code * 2 % 4294967296 + pack[q]
        q += 1
    if i % {0} < {1}:
        h = 2
    else:
        h = 0
    total = c[h] + c[h + 1]
    step = (high - low + 1) // total
    v = (code - low) // step
    if v < c[h]:
        s = 0
        high = low + step * c[h] - 1
    else:
        s = 1
        low = low + step * c[h]
    c[h + s] += 1
    data.append(s)
`,
    enc:`pack = [[]]
for d in data:
    p = []
    low = 0
    high = 4294967295
    c = [1, 1, 1, 1]
    for i in range(len(d)):
        h = 0
        if i % {0} < {1}:
            h = 2
        total = c[h] + c[h + 1]
        step = (high - low + 1) // total
        if d[i] == 0:
            high = low + step * c[h] - 1
        else:
            low = low + step * c[h]
        c[h + d[i]] += 1
        while low ^ high < 2147483648:
            p.append(low >> 31)
            low = low * 2 % 4294967296
            high = high * 2 % 4294967296 + 1
    done = 0
    for k in range(1, 33):
        if done == 0:
            sh = 32 - k
            v = ((low + (1 << sh) - 1) >> sh) << sh
            if v <= high:
                for t in range(k):
                    p.append(v >> (31 - t) & 1)
                done = 1
    pack.append(p)
` },

  { id:'e2-15', from:'2-15', name:'通訊線路的一天', en:'A Day on the Link', limit:3000000,
    hint:{ zh:'線路上有四種訊號，五天的紀錄各一份。\n白天和半夜，哪一種訊號比較多？\n① 看到一個訊號後，要把它的次數加多少？\n② 次數加到多大就減半，才不會讓舊紀錄拖住新的變化？',
           en:'Four kinds of signal on the line, one record for each of five days.\nWhich signal is common by day, and which at night?\n① After seeing a signal, how much should its count go up?\n② How big may the counts get before halving, so old records do not hold back new changes?' },
    stars:[17725, 13147, 12524],
    blanks:[
      { answer:'4', int:[1, 16], tries:['1', '2', '4', '8'] },
      { answer:'126', int:[8, 4000], tries:['30', '126', '500', '2000'] },
    ],
    dec:`data = []
pack = pack + [0] * 40
low = 0
high = 0
code = 0
q = 0
c = [1, 1, 1, 1]
for i in range(1728):
    while low ^ high < 2147483648:
        low = low * 2 % 4294967296
        high = high * 2 % 4294967296 + 1
        code = code * 2 % 4294967296 + pack[q]
        q += 1
    total = c[0] + c[1] + c[2] + c[3]
    step = (high - low + 1) // total
    v = (code - low) // step
    s = 0
    cum = 0
    while cum + c[s] <= v:
        cum += c[s]
        s += 1
    data.append(s)
    high = low + step * (cum + c[s]) - 1
    low = low + step * cum
    c[s] += {0}
    if total > {1}:
        for j in range(4):
            c[j] = (c[j] + 1) // 2
`,
    enc:`def put(p, v, w):
    for i in range(w):
        p.append(v >> (w - 1 - i) & 1)
pack = [[]]
for d in data:
    p = []
    low = 0
    high = 4294967295
    c = [1, 1, 1, 1]
    for s in d:
        while low ^ high < 2147483648:
            p.append(low >> 31)
            low = low * 2 % 4294967296
            high = high * 2 % 4294967296 + 1
        total = c[0] + c[1] + c[2] + c[3]
        step = (high - low + 1) // total
        cum = 0
        for j in range(s):
            cum += c[j]
        high = low + step * (cum + c[s]) - 1
        low = low + step * cum
        c[s] += {0}
        if total > {1}:
            for j in range(4):
                c[j] = (c[j] + 1) // 2
    j = 32
    while ((low + (1 << j) - 1) >> j << j) > high:
        j -= 1
    put(p, (low + (1 << j) - 1) >> j, 32 - j)
    pack.append(p)
` },

  { id:'e2-16', from:'2-16', name:'日本筆友的信', en:'Letter from a Pen Pal', limit:6000000,
    hint:{ zh:'信是用羅馬拼音寫的，三封各有兩三段。\n① 一個字母出現以後，下一個字母是不是跟著它變？（看看 k 後面接什麼、s 後面接什麼）\n② 每看到一次，這個字母的份量要加多少，才跟得上這個人的習慣？',
           en:'The letters are written in romaji, three letters of two or three paragraphs each.\n① Once a letter has appeared, does the next one depend on it? (What follows k? What follows s?)\n② Each time a letter is seen, how much weight should it gain to keep up with this writer\'s habits?' },
    stars:[13843, 13114, 11409],
    blanks:[
      { answer:'prev', options:['0', 'prev', 'prev // 4'] },
      { answer:'24', int:[1, 64], tries:['1', '4', '8', '24', '60'] },
    ],
    dec:`data = []
pack = pack + [0] * 40
n = read(12)
code = read(32)
q = 44
T = [0] * 1849
low = 0
high = 4294967295
prev = 0
for i in range(n):
    while low ^ high < 2147483648:
        low = low * 2 % 4294967296
        high = high * 2 % 4294967296 + 1
        code = code * 2 % 4294967296 + pack[q]
        q += 1
    base = {0} * 43
    total = 0
    for s in range(43):
        total += T[base + s] * {1} + 1
    step = (high - low + 1) // total
    v = (code - low) // step
    s = 0
    cum = T[base] * {1} + 1
    while cum <= v:
        s += 1
        cum += T[base + s] * {1} + 1
    data.append(s)
    high = low + step * cum - 1
    low = low + step * (cum - T[base + s] * {1} - 1)
    T[base + s] += 1
    prev = s
`,
    enc:`def put(p, v, w):
    for i in range(w):
        p.append(v >> (w - 1 - i) & 1)
pack = [[]]
for d in data:
    p = []
    put(p, len(d), 12)
    T = [0] * 1849
    low = 0
    high = 4294967295
    prev = 0
    i = 0
    for s in d:
        while low ^ high < 2147483648:
            p.append(low >> 31)
            low = low * 2 % 4294967296
            high = high * 2 % 4294967296 + 1
        base = {0} * 43
        total = 0
        for j in range(43):
            total += T[base + j] * {1} + 1
        step = (high - low + 1) // total
        cum = 0
        for j in range(s):
            cum += T[base + j] * {1} + 1
        hi = cum + T[base + s] * {1} + 1
        high = low + step * hi - 1
        low = low + step * cum
        T[base + s] += 1
        prev = s
        i += 1
    j = 32
    while ((low + (1 << j) - 1) >> j << j) > high:
        j -= 1
    put(p, (low + (1 << j) - 1) >> j, 32 - j)
    pack.append(p)
` },

  { id:'e2-17', from:'2-17', name:'同一段雜訊，收到十次', en:'The Same Noise, Ten Times', limit:1500000,
    hint:{ zh:'十次收到的雜訊，每次都錯了幾個字。\n十份放在一起看，哪些字是十份都一樣的？\n① 出現的字母一共有幾種？一個字母要用幾個 bits 才分得開？\n② 修改的位置最大到哪裡？用幾個 bits 才寫得下？',
           en:'Ten receptions of the same noise, each with a few wrong letters.\nPut the ten side by side: which letters are the same in all of them?\n① How many different letters appear? How many bits tell them apart?\n② How far along can an edit be? How many bits hold a position?' },
    stars:[11360, 9207, 7548],
    blanks:[
      { answer:'3', int:[1, 8], tries:['2', '3', '4', '5'] },
      { answer:'11', int:[1, 16], tries:['10', '11', '12', '16'] },
    ],
    dec:`data = []
T = [5, 6, 14, 16, 17, 18, 23, 25]
R = []
for i in range(1348):
    R.append(read({0}))
i = 0
for e in range(read(6)):
    p = read({1})
    o = read(2)
    while i < p:
        data.append(T[R[i]])
        i += 1
    if o < 1:
        data.append(T[read({0})])
        i += 1
    elif o < 2:
        data.append(T[read({0})])
    else:
        i += 1
while i < 1348:
    data.append(T[R[i]])
    i += 1
`,
    enc:`def put(p, v, w):
    for i in range(w):
        p.append(v >> (w - 1 - i) & 1)
def agree(r, i, x, j):
    n = 0
    while n < 8:
        if i + n < len(r) and j + n < len(x) and r[i + n] != x[j + n]:
            return n
        n += 1
    return n
def align(r, x, ops, vl, vd, vi):
    i = 0
    j = 0
    while i < len(r) or j < len(x):
        if i >= len(r):
            ops.append(1)
            ops.append(i)
            ops.append(x[j])
            vi[i * 8 + x[j]] += 1
            j += 1
        elif j >= len(x):
            ops.append(2)
            ops.append(i)
            ops.append(0)
            vd[i] += 1
            i += 1
        elif r[i] == x[j]:
            vl[i * 8 + x[j]] += 1
            i += 1
            j += 1
        else:
            a = agree(r, i + 1, x, j + 1)
            b = agree(r, i + 1, x, j)
            c = agree(r, i, x, j + 1)
            if a >= b and a >= c:
                ops.append(0)
                ops.append(i)
                ops.append(x[j])
                vl[i * 8 + x[j]] += 1
                i += 1
                j += 1
            elif b >= c:
                ops.append(2)
                ops.append(i)
                ops.append(0)
                vd[i] += 1
                i += 1
            else:
                ops.append(1)
                ops.append(i)
                ops.append(x[j])
                vi[i * 8 + x[j]] += 1
                j += 1
T = [5, 6, 14, 16, 17, 18, 23, 25]
C = []
for d in data:
    x = []
    for s in d:
        for t in range(8):
            if T[t] == s:
                x.append(t)
    C.append(x)
ref = C[0]
for rnd in range(3):
    vl = [0] * (len(ref) * 8)
    vd = [0] * len(ref)
    vi = [0] * (len(ref) * 8 + 8)
    E = []
    for x in C:
        ops = []
        align(ref, x, ops, vl, vd, vi)
        E.append(ops)
    new = []
    for i in range(len(ref) + 1):
        for l in range(8):
            if vi[i * 8 + l] * 2 > len(C):
                new.append(l)
        if i < len(ref):
            if vd[i] * 2 <= len(C):
                best = 0
                for l in range(8):
                    if vl[i * 8 + l] > vl[i * 8 + best]:
                        best = l
                new.append(best)
    ref = new
sh = []
for t in ref:
    put(sh, t, {0})
pack = [sh]
for ops in E:
    p = []
    put(p, len(ops) // 3, 6)
    for e in range(len(ops) // 3):
        put(p, ops[e * 3 + 1], {1})
        put(p, ops[e * 3], 2)
        if ops[e * 3] < 2:
            put(p, ops[e * 3 + 2], {0})
    pack.append(p)
` },

  { id:'e2-18', from:'2-18', name:'用過的字', en:'Words Already Played', limit:6000000,
    hint:{ zh:'三季的字都照字母排好，一季 700 個。\n看看相鄰兩個字：開頭有多少個字母一樣？\n① 這個「一樣的字數」通常多小？\n② 用過的字母，每個字母要花多少 bits 才划算？',
           en:'Three seasons of words, sorted alphabetically, 700 per season.\nLook at two neighbours: how many opening letters are the same?\n① How small is that shared count, usually?\n② How many bits should each letter cost to be worth it?' },
    stars:[91460, 77152, 73869],
    blanks:[
      { answer:'1', int:[0, 8], tries:['0', '1', '2', '3', '5'] },
      { answer:'huffman(Q, R)', options:['R[read(5)]', 'R[rice(2)]', 'huffman(Q, R)'] },
    ],
    dec:`data = []
Q = [0, 0, 0, 2, 8, 5, 4, 2, 2, 4]
R = '\\neailnorstchmpubdgyfkvwjqxz'
w = [''] * 30
for k in range(700):
    p = rice({0})
    for i in range(p):
        data.append(w[i])
    while 1:
        c = {1}
        data.append(c)
        if c == '\\n':
            break
        w[p] = c
        p += 1
`,
    enc:`def put(p, v, w):
    for i in range(w):
        p.append(v >> (w - 1 - i) & 1)
Q = [0, 0, 0, 2, 8, 5, 4, 2, 2, 4]
R = [0, 5, 1, 9, 12, 14, 15, 18, 19, 20, 3, 8, 13, 16, 21, 2, 4, 7, 25, 6, 11, 22, 23, 10, 17, 24, 26]
mode = "{1}"
pr = [0] * 27
cd = [0] * 27
ln = [0] * 27
first = 0
k = 0
for L in range(1, 10):
    for t in range(Q[L]):
        cd[R[k]] = first + t
        ln[R[k]] = L
        pr[R[k]] = k
        k += 1
    first = (first + Q[L]) * 2
def rice(p, v, k):
    for i in range(v >> k):
        p.append(1)
    p.append(0)
    put(p, v % (1 << k), k)
pack = [[]]
for d in data:
    p = []
    prev = []
    word = []
    for s in d:
        if s == 0:
            n = 0
            while n < len(prev) and n < len(word) and prev[n] == word[n]:
                n += 1
            rice(p, n, {0})
            for x in range(n, len(word)):
                if mode == "huffman(Q, R)":
                    put(p, cd[word[x]], ln[word[x]])
                elif mode == "R[read(5)]":
                    put(p, pr[word[x]], 5)
                else:
                    rice(p, pr[word[x]], 2)
            if mode == "huffman(Q, R)":
                put(p, cd[0], ln[0])
            elif mode == "R[read(5)]":
                put(p, pr[0], 5)
            else:
                rice(p, pr[0], 2)
            prev = word
            word = []
        else:
            word.append(s)
    pack.append(p)
` },

  { id:'e2-19', from:'2-19', name:'斜斜的霓虹燈', en:'The Slanted Neon Sign', limit:300000,
    hint:{ zh:'五塊招牌有什麼共同的地方？\n① 五塊加起來，用到幾種不同的字母？記住其中一個要幾個 bits？\n② 每塊招牌各自不同的地方，最大是多少？要幾個 bits？',
           en:'What do the five signs have in common?\n① Across all five, how many different letters appear? How many bits to name one?\n② Where the signs differ, how big does that get? How many bits?' },
    stars:[1546, 1457, 1412],
    blanks:[
      { answer:'4', int:[1, 8], tries:['3', '4', '5', '8'] },
      { answer:'2', int:[1, 8], tries:['1', '2', '3', '4'] },
    ],
    dec:`data = []
read(350)
sx = read({1}) + 1
sy = read({1}) + 1
sl = read({1}) + 1
L = []
for k in range(read(4)):
    L.append(read({0}))
H = 7 * sy
S = (H - 1) // sl
for y in range(H):
    data.append(' ' * (1 + S - y // sl))
    for g in L:
        for c in range(6):
            v = 0
            if c < 5:
                v = pack[35 * g + 5 * (y // sy) + c]
            data.append(' #'[v] * sx)
    data.append(' ' * (1 + y // sl))
    data.append('\\n')
`,
    enc:`def put(p, v, w):
    for i in range(w):
        p.append(v >> (w - 1 - i) & 1)
def fit(rows, sx, sy, sl, gl):
    H = len(rows)
    if H != 7 * sy:
        return 0
    S = (H - 1) // sl
    M = len(rows[0]) - 2 - S
    if M <= 0 or M % (6 * sx):
        return 0
    n = M // (6 * sx)
    if n > 15:
        return 0
    for k in range(n):
        for r in range(7):
            off = 1 + S - r * sy // sl
            for c in range(5):
                gl.append(rows[r * sy][off + 6 * k * sx + c * sx])
    for y in range(H):
        off = 1 + S - y // sl
        for x in range(len(rows[y])):
            e = 0
            if x >= off and x < off + 6 * n * sx:
                q = (x - off) // sx
                if q % 6 < 5:
                    e = gl[q // 6 * 35 + 5 * (y // sy) + q % 6]
            if rows[y][x] != e:
                return 0
    return n
F = []
per = []
for d in data:
    rows = []
    row = []
    for s in d:
        if s == 0:
            rows.append(row)
            row = []
        else:
            row.append(s // 2)
    best = []
    for sx in range(1, 5):
        for sy in range(1, 5):
            for sl in range(1, 5):
                gl = []
                n = fit(rows, sx, sy, sl, gl)
                if n and not best:
                    best = [sx, sy, sl, n]
                    best.append(gl)
    gl = best[4]
    idx = []
    for k in range(best[3]):
        f = 0
        found = 100
        while f * 35 < len(F):
            same = 1
            for t in range(35):
                if F[f * 35 + t] != gl[k * 35 + t]:
                    same = 0
            if same:
                found = f
            f += 1
        if found == 100:
            found = f
            for t in range(35):
                F.append(gl[k * 35 + t])
        idx.append(found)
    per.append([best[0], best[1], best[2], idx])
pack = [F]
for e in per:
    p = []
    put(p, e[0] - 1, {1})
    put(p, e[1] - 1, {1})
    put(p, e[2] - 1, {1})
    put(p, len(e[3]), 4)
    for g in e[3]:
        put(p, g, {0})
    pack.append(p)
` },

  { id:'e2-20', from:'2-20', name:'船長的資料夾', en:'The Captain\'s Folder', limit:1500000,
    hint:{ zh:'資料夾裡有五種東西：大字封面、一串數字、幾段筆記、索引、一行線路紀錄。\n① 筆記和索引的字母，每個要花幾個 bits？函式庫裡哪個工具適合用在這裡？\n② 線路紀錄裡，兩個 E 之間通常隔多遠？\n③ 索引裡，相鄰兩個日期通常差多少？',
           en:'The folder holds five things: a big-letter cover, a run of numbers, some notes, an index and one line of link log.\n① How many bits per letter in the notes and index? Which library tool fits here?\n② In the link log, how far apart are two Es usually?\n③ In the index, how far apart are two neighbouring dates usually?' },
    stars:[19675, 16204, 15723],
    blanks:[
      { answer:'huffman(Q, R)', options:['read(6)', 'R[read(6)]', 'huffman(Q, R)'] },
      { answer:'5', int:[0, 9], tries:['3', '4', '5', '6', '8'] },
      { answer:'4', int:[0, 9], tries:['2', '4', '5', '7'] },
    ],
    dec:`data = []
Q = [0, 0, 0, 2, 7, 3, 9, 5, 4, 4, 15, 2]
R = [1, 39, 35, 42, 47, 48, 50, 51, 52, 38, 43, 45, 4, 37, 40, 41, 46, 49, 53, 55, 57, 3, 25, 33, 36, 44, 0, 24, 32, 54, 18, 19, 20, 21, 9, 13, 15, 16, 17, 22, 23, 26, 27, 28, 29, 30, 31, 34, 56, 5, 8]
def num(v):
    if v > 9:
        num(v // 10)
    data.append(5 + v % 10)
B = [0] * 20
for r in range(9):
    p = 0
    v = 1
    while p < 20:
        for j in range(rice(0) + 1):
            B[p] = v
            p += 1
        v = 3 - v
    for k in range(2):
        for j in range(60):
            data.append(B[j // 3])
        data.append(0)
for r in range(30):
    x = read(2)
    num(read(10 + 4 * x - (x > 1)))
    data.append(0)
for i in range(read(11)):
    data.append({0})
data.append(0)
for r in range(10):
    while 1:
        s = {0}
        data.append(s)
        if s == 1:
            break
    p = 0
    for j in range(rice(1) + 2):
        if j:
            data.append(3)
            data.append(1)
        p += rice({2}) + 1
        num(p)
    data.append(0)
p = 0
while p < 320:
    g = min(rice({1}), 320 - p)
    for j in range(g):
        data.append(4)
    p += g
    if p < 320:
        data.append(21)
        p += 1
data.append(0)
`,
    enc:`def put(p, v, w):
    for i in range(w):
        p.append(v >> (w - 1 - i) & 1)
Q = [0, 0, 0, 2, 7, 3, 9, 5, 4, 4, 15, 2]
R = [1, 39, 35, 42, 47, 48, 50, 51, 52, 38, 43, 45, 4, 37, 40, 41, 46, 49, 53, 55, 57, 3, 25, 33, 36, 44, 0, 24, 32, 54, 18, 19, 20, 21, 9, 13, 15, 16, 17, 22, 23, 26, 27, 28, 29, 30, 31, 34, 56, 5, 8]
mode = "{0}"
pr = [0] * 64
cd = [0] * 64
ln = [0] * 64
first = 0
k = 0
for L in range(1, 12):
    for t in range(Q[L]):
        cd[R[k]] = first + t
        ln[R[k]] = L
        pr[R[k]] = k
        k += 1
    first = (first + Q[L]) * 2
def rice(p, v, k):
    for i in range(v >> k):
        p.append(1)
    p.append(0)
    put(p, v % (1 << k), k)
def letter(p, s):
    if mode == "huffman(Q, R)":
        put(p, cd[s], ln[s])
    elif mode == "R[read(6)]":
        put(p, pr[s], 6)
    else:
        put(p, s, 6)
pack = [[]]
for d in data:
    p = []
    lines = []
    cur = []
    for s in d:
        if s == 0:
            lines.append(cur)
            cur = []
        else:
            cur.append(s)
    nl = len(lines)
    for r in range(9):
        row = lines[2 * r]
        run = 0
        v = 1
        for j in range(20):
            if row[3 * j] == v:
                run += 1
            else:
                rice(p, run - 1, 0)
                v = row[3 * j]
                run = 1
        rice(p, run - 1, 0)
    for r in range(18, 48):
        v = 0
        for s in lines[r]:
            v = v * 10 + s - 5
        x = len(lines[r]) - 3
        put(p, x, 2)
        put(p, v, 10 + 4 * x - (x > 1))
    prose = []
    for r in range(48, nl - 11):
        if r > 48:
            prose.append(0)
        for s in lines[r]:
            prose.append(s)
    put(p, len(prose), 11)
    for s in prose:
        letter(p, s)
    for r in range(nl - 11, nl - 1):
        line = lines[r]
        k = 0
        while line[k] != 1:
            letter(p, line[k])
            k += 1
        letter(p, 1)
        nums = []
        v = 0
        for t in range(k + 1, len(line)):
            if line[t] == 3:
                nums.append(v)
                v = 0
            elif line[t] > 4:
                v = v * 10 + line[t] - 5
        nums.append(v)
        rice(p, len(nums) - 2, 1)
        prev = 0
        for q in nums:
            rice(p, q - prev - 1, {2})
            prev = q
    srv = lines[nl - 1]
    g = 0
    for s in srv:
        if s == 4:
            g += 1
        else:
            rice(p, g, {1})
            g = 0
    if g > 0:
        rice(p, g, {1})
    pack.append(p)
` },

  { id:'e2-21', from:'2-21', name:'船長收著的封包', en:'The Packet the Captain Kept', limit:1500000,
    hint:{ zh:'這是一份老格式的壓縮檔：檔頭先列出有哪些字元、各用幾 bits，後面是壓過的表格文字。\n一行一行看那張表格，有沒有跟前面一樣的地方？\n① 一樣的部分最遠要往回看多遠？要幾個 bits 才寫得下？② 一樣的長度，哪一種寫法最省？\n③ 沒有一樣的字元，要不要用檔頭裡現成的那張表？',
           en:'This is an archive in an old format: the header lists the characters and their bit lengths, then comes the compressed table text.\nRead the table line by line: does anything match what came before?\n① How far back can a match be? How many bits to write that? ② Which way of writing the match length is cheapest?\n③ For characters with no match, should you use the table already in the header?' },
    stars:[16898, 14379, 13253],
    blanks:[
      { answer:'10', int:[1, 16], tries:['6', '8', '10', '11', '13'] },
      { answer:'rice(2) + 3', options:['read(5) + 3', 'rice(2) + 3', 'gamma() + 2'] },
      { answer:'huffman(Q, R)', options:['read(7)', 'huffman(Q, R)'] },
    ],
    dec:`data = []
def put(v, w):
    for j in range(w):
        data.append(v >> w - 1 - j & 1)
U = [0] * 128
for b in range(128):
    U[b] = read(1)
L = [0] * 128
n = 0
for b in range(128):
    if U[b]:
        L[b] = read(4)
        n += 1
put(n, 8)
C = [0] * 128
Q = [0] * 16
R = []
c = -1
p = 0
for e in range(1, 16):
    for b in range(128):
        if L[b] == e:
            c = (c + 1) << (e - p)
            p = e
            C[b] = c
            Q[e] += 1
            R.append(b)
            put(b, 8)
            put(e, 5)
t = []
n = read(12)
while len(t) < n:
    if read(1):
        l = {1}
        d = read({0}) + 1
        copy(t, d, l)
    else:
        t.append({2})
for x in t:
    put(C[x], L[x])
`,
    enc:`def put(p, v, w):
    for i in range(w):
        p.append(v >> (w - 1 - i) & 1)
def rd(d, ps, w):
    v = 0
    for i in range(w):
        v = v * 2 + d[ps[0]]
        ps[0] += 1
    return v
def gam(p, v):
    z = 0
    while (v >> (z + 1)) > 0:
        z += 1
    for i in range(z):
        p.append(0)
    p.append(1)
    put(p, v - (1 << z), z)
def rice(p, v, k):
    for i in range(v >> k):
        p.append(1)
    p.append(0)
    put(p, v % (1 << k), k)
ml = "{1}"
lit = "{2}"
cap = 400
if ml == "read(5) + 3":
    cap = 34
maxd = 1 << {0}
pack = [[]]
for d in data:
    ps = [0]
    n = rd(d, ps, 8)
    L = [0] * 128
    for e in range(n):
        b = rd(d, ps, 8)
        L[b] = rd(d, ps, 5)
    cd = [0] * 128
    ln = [0] * 128
    Q = [0] * 16
    R = []
    c = -1
    q = 0
    for e in range(1, 16):
        for b in range(128):
            if L[b] == e:
                c = (c + 1) << (e - q)
                q = e
                cd[b] = c
                ln[b] = e
                Q[e] += 1
                R.append(b)
    t = []
    while ps[0] < len(d):
        v = 0
        k = 0
        for e in range(1, 16):
            v = v * 2 + d[ps[0]]
            ps[0] += 1
            if v < Q[e]:
                t.append(R[k + v])
                break
            v -= Q[e]
            k += Q[e]
    p = []
    for b in range(128):
        p.append(min(L[b], 1))
    for b in range(128):
        if L[b]:
            put(p, L[b], 4)
    NT = len(t)
    put(p, NT, 12)
    head = [0] * 2097152
    prv = [0] * (NT + 1)
    ins = 0
    i = 0
    while i < NT:
        while ins < i:
            if ins + 2 < NT:
                key = (t[ins] * 128 + t[ins + 1]) * 128 + t[ins + 2]
                prv[ins] = head[key]
                head[key] = ins + 1
            ins += 1
        best = 0
        bd = 0
        if i + 2 < NT:
            cand = head[(t[i] * 128 + t[i + 1]) * 128 + t[i + 2]]
            tr = 0
            while cand > 0 and tr < 60:
                j = cand - 1
                if i - j > maxd:
                    break
                l = 0
                while i + l < NT and l < cap and t[j + l] == t[i + l]:
                    l += 1
                if l > best:
                    best = l
                    bd = i - j
                cand = prv[j]
                tr += 1
        if best >= 3:
            p.append(1)
            if ml == "gamma() + 2":
                gam(p, best - 2)
            elif ml == "rice(2) + 3":
                rice(p, best - 3, 2)
            else:
                put(p, best - 3, 5)
            put(p, bd - 1, {0})
            i += best
        else:
            p.append(0)
            if lit == "huffman(Q, R)":
                put(p, cd[t[i]], ln[t[i]])
            else:
                put(p, t[i], 7)
            i += 1
    pack.append(p)
` },
];

// 把填的字代進範本
const easyFill = (L, fill, key) => L[key].replace(/\{(\d)\}/g, (_, k) => fill[k] ?? '');
