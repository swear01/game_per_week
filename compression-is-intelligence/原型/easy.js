// 快速體驗：不用寫程式，只要在幾個空格裡挑選項。資料借正式題目（from），decoder 與 encoder 是範本。
// 範本裡的 {k} 換成第 k 個空格選到的值；選項是數字就直接代入，是物件就代入它的 dec（decoder）或 enc（encoder），
// 物件裡還可以再有 {k}。{k} 單獨一行時，整段照那一行的縮排縮進去。
// stars 由 tools/easy_check.py 列舉所有組合算出來核對。
const EASY = [
  { id:'e1', from:'1-1', name:'卡住的按鍵', en:'The Stuck Key', limit:1000000,
    hint:{ zh:'按鍵卡住了，同一個字一直打。要把它送回岸上，送什麼最省？',
           en:'A key got stuck and typed one letter over and over. What is the cheapest thing to send?' },
    stars:[30270, 336, 300],
    blanks:[
      { q:{ zh:'送什麼', en:'What to send' }, opts:[
        { label:{ zh:'每一個字', en:'Every letter' },
          dec:`data = []
while len(data) * {1} < len(pack):
    data.append(read({1}))`,
          enc:`for c in d:
    put(p, c, {1})` },
        { label:{ zh:'一個字＋重複幾次', en:'One letter + how many times' },
          dec:`key = read({1})
data = [key] * read({2})`,
          enc:`put(p, d[0], {1})
put(p, len(d), {2})` } ] },
      { q:{ zh:'一個字用幾 bits', en:'Bits per letter' }, opts:[8, 5] },
      { q:{ zh:'次數用幾 bits', en:'Bits for the count' }, opts:[8, 10, 11, 16] },
    ],
    dec:`{0}
`,
    enc:`def put(p, v, w):
    for i in range(w):
        p.append(v >> (w - 1 - i) & 1)
pack = [[]]
for d in data:
    p = []
    {0}
    pack.append(p)
` },

  { id:'e2', from:'1-2', name:'試打新鍵盤', en:'The New Keyboard', limit:1000000,
    hint:{ zh:'新鍵盤到了，有人一直重打同一串字。',
           en:'The new keyboard arrived, and someone kept typing the same run of keys.' },
    stars:[10259, 586, 548],
    blanks:[
      { q:{ zh:'送什麼', en:'What to send' }, opts:[
        { label:{ zh:'每一個字', en:'Every letter' },
          dec:`data = []
while len(data) * 5 < len(pack):
    data.append(read(5))`,
          enc:`for c in d:
    put(p, c, 5)` },
        { label:{ zh:'一組字＋重複幾次', en:'One run + how many times' },
          dec:`unit = []
for i in range(read(4)):
    unit.append(read(5))
data = unit * read({1})`,
          enc:`m = 1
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
put(p, len(d) // m, {1})` } ] },
      { q:{ zh:'次數用幾 bits', en:'Bits for the count' }, opts:[4, 6, 7, 8, 16] },
    ],
    dec:`{0}
`,
    enc:`def put(p, v, w):
    for i in range(w):
        p.append(v >> (w - 1 - i) & 1)
pack = [[]]
for d in data:
    p = []
    {0}
    pack.append(p)
` },

  { id:'e3', from:'1-3', name:'數學家的訊息', en:"A Mathematician's Message", limit:2000000,
    hint:{ zh:'數學家寄來一長串質數。看懂它是什麼，就幾乎不用送了。',
           en:'The mathematician sent a long list of primes. Once you see what it is, there is almost nothing left to send.' },
    stars:[14158, 6045, 694],
    blanks:[
      { q:{ zh:'送什麼', en:'What to send' }, opts:[
        { label:{ zh:'每一個數字', en:'Every digit' },
          dec:`data = []
while len(data) * 4 < len(pack):
    data.append(read(4))`,
          enc:`for c in d:
    put(p, c, 4)` },
        { label:{ zh:'第一個數＋每次加多少', en:'First number + each step up' },
          dec:`def f(n):
    if n:
        f(n // 10)
        data.append(n % 10)
data = []
n = read(20)
f(n)
for i in range(read(10)):
    n += read({1})
    data.append(10)
    f(n)`,
          enc:`put(p, ns[0], 20)
put(p, len(ns) - 1, 10)
for i in range(1, len(ns)):
    put(p, ns[i] - ns[i - 1], {1})` },
        { label:{ zh:'從哪裡開始＋找多遠（自己算質數）', en:'Where to start + how far (work out the primes)' },
          dec:`def f(n):
    if n:
        f(n // 10)
        data.append(n % 10)
data = []
n = read(20)
for i in range(read(12)):
    d = 2
    while d * d <= n and n % d:
        d += 1
    if d * d > n:
        if data:
            data.append(10)
        f(n)
    n += 1`,
          enc:`put(p, ns[0], 20)
put(p, ns[len(ns) - 1] - ns[0] + 1, 12)` } ] },
      { q:{ zh:'每次加多少用幾 bits', en:'Bits per step' }, opts:[4, 5, 6, 7, 8] },
    ],
    dec:`{0}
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
    {0}
    pack.append(p)
` },
];

// 把範本填好。mark 時，代入的數字前後加 \x01 \x02，畫面用來標顏色。回傳 [程式, 用到的空格]
function easyFill(L, choice, key, mark) {
  const used = new Set();
  const val = k => { used.add(+k); const o = L.blanks[k].opts[choice[k]]; return typeof o === 'object' ? o[key] : String(o); };
  let s = L[key];
  for (let i = 0; i < 4 && /\{\d\}/.test(s); i++)
    s = s.replace(/^( *)\{(\d)\}$/gm, (_, ind, k) => val(k).replace(/^/gm, ind))
         .replace(/\{(\d)\}/g, (_, k) => { const v = val(k); return mark && !v.includes('\n') ? `\x01${v}\x02` : v; });
  return [s, used];
}
