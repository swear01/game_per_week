// 快速體驗：程式大部分寫好了，玩家只在一兩個空格裡打字，填進關鍵的部分。
// 資料借正式題目（from）。dec 是畫面上的 decoder，enc 是看不到的 encoder；兩邊的 {k} 都換成第 k 格填的字。
// 每一格：answer 是作者的答案，tries 是 tools/easy_check.py 拿來試的答案（算 stars 用），int 是只能填這個範圍的整數。
const EASY = [
  { id:'e1', from:'1-1', name:'卡住的按鍵', en:'The Stuck Key', limit:1000000,
    hint:{ zh:'按鍵卡住了，同一個字最多連打 2000 次。\n① 次數 n 要用幾個 bits 存？\n② 怎麼用 key 和 n 把資料還原？',
           en:'A key got stuck and typed one letter up to 2000 times.\n① How many bits does the count n need?\n② How do you rebuild the data from key and n?' },
    stars:[339, 321, 317],
    blanks:[
      { answer:'11', int:[1, 32], tries:['10', '11', '12', '16'] },
      { answer:'[key] * n', tries:['[key] * n', '[key]', 'key * n'] },
    ],
    dec:`key = read(5)
n = read({0})
data = {1}
`,
    enc:`def put(p, v, w):
    for i in range(w):
        p.append(v >> (w - 1 - i) & 1)
pack = [[]]
for d in data:
    p = []
    put(p, d[0], 5)
    put(p, len(d), {0})
    pack.append(p)
` },

  { id:'e2', from:'1-2', name:'試打新鍵盤', en:'The New Keyboard', limit:1000000,
    hint:{ zh:'有人在新鍵盤上把同一串字重打了好幾遍，最多 70 遍。\n① 遍數 t 要用幾個 bits 存？\n② 怎麼用 unit 和 t 把資料還原？',
           en:'Someone typed the same run of keys over and over, up to 70 times.\n① How many bits does the count t need?\n② How do you rebuild the data from unit and t?' },
    stars:[601, 567, 563],
    blanks:[
      { answer:'7', int:[1, 32], tries:['6', '7', '8', '16'] },
      { answer:'unit * t', tries:['unit * t', 'unit', '[unit] * t'] },
    ],
    dec:`unit = []
for i in range(read(4)):
    unit.append(read(5))
t = read({0})
data = {1}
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
    put(p, m, 4)
    for i in range(m):
        put(p, d[i], 5)
    put(p, len(d) // m, {0})
    pack.append(p)
` },

  { id:'e3', from:'1-3', name:'數學家的訊息', en:"A Mathematician's Message", limit:2000000,
    hint:{ zh:'數學家寄來一長串數字，pack 裡只有「從哪裡開始」和「往後找幾個」。\n哪些數字要寫出來？',
           en:'The mathematician sent a long list of numbers. The pack only says where to start and how far to look.\nWhich numbers get written out?' },
    stars:[729, 729, 729],
    blanks:[
      { answer:'prime(n)', tries:['prime(n)', '1', 'n % 2'] },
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
n = read(20)
for i in range(read(12)):
    if {0}:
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
    put(p, ns[0], 20)
    put(p, ns[len(ns) - 1] - ns[0] + 1, 12)
    pack.append(p)
` },
];

// 把填的字代進範本
const easyFill = (L, fill, key) => L[key].replace(/\{(\d)\}/g, (_, k) => fill[k] ?? '');
