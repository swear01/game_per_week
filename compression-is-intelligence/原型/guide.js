// 說明書。解鎖條件：cleared = 過關（拿到一星）的題數、stars = 總星數、level = 過了某一題、chapter = 某一章一般題全部過關。
// 函式庫一開始全部開放；價錢見 engine.py 的 LIBSRC／LIBCOST。
// 說明書的圖：直接產生 inline SVG，顏色跟著頁面的 CSS 變數走。
const FIG = {
  screen(l) {
    const T = l === 'zh'
      ? { name:'← 題名', run:'結果與星星', area:'程式', bits:'每行 bits' }
      : { name:'← level', run:'result and stars', area:'program', bits:'bits per line' };
    return `<svg viewBox="0 0 560 270" width="560">
<rect x="0.5" y="0.5" width="559" height="269"/>
<line x1="0" y1="28" x2="560" y2="28"/><line x1="0" y1="240" x2="560" y2="240"/>
<line x1="190" y1="28" x2="190" y2="240"/><line x1="440" y1="28" x2="440" y2="240"/>
<line x1="0" y1="52" x2="440" y2="52"/><line x1="0" y1="74" x2="190" y2="74"/><line x1="395" y1="52" x2="395" y2="240"/>
<text x="10" y="19">${T.name}</text><text x="550" y="19" text-anchor="end" class="hi">guide</text>
<text x="48" y="45" text-anchor="middle" class="hi">data</text><text x="142" y="45" text-anchor="middle">symbols</text>
<text x="18" y="68">1</text><text x="48" y="68">2</text><text x="78" y="68">3</text>
<text x="232" y="45" text-anchor="middle">encoder</text><text x="315" y="45" text-anchor="middle" class="hi">decoder</text><text x="400" y="45" text-anchor="middle">pack</text>
<text x="95" y="160" text-anchor="middle" class="gold">data</text>
<text x="292" y="150" text-anchor="middle" class="gold">${T.area}</text>
<text x="417" y="150" text-anchor="middle" font-size="11">${T.bits.split(' ').map((w, i) => `<tspan x="417" dy="${i ? 13 : 0}">${w}</tspan>`).join('')}</text>
<text x="452" y="50" class="gold">size</text><text x="452" y="110" class="gold">targets</text><text x="452" y="170" class="gold">steps</text>
<text x="452" y="128">★ ★★ ★★★</text><text x="452" y="146">raw</text><text x="452" y="188">limit</text>
<text x="10" y="259">${T.run}</text><text x="550" y="259" text-anchor="end" class="hi">run</text>
</svg>`;
  },
  // 一排 bits；groups 是 [長度, 說明]，一組一行往下排；cursor 為 true 時在最後標出 p[0]
  bits(b, groups, cursor) {
    const w = 26, x0 = 4, y0 = cursor ? 22 : 4, n = groups.reduce((s, g) => s + g[0], 0);
    let s = '', at = 0;
    [...b].forEach((c, i) => s += `<rect x="${x0 + i * w + .5}" y="${y0 + .5}" width="${w}" height="${w}"${i < n ? ' class="on"' : ''}/>`
      + `<text x="${x0 + i * w + w / 2}" y="${y0 + 18}" text-anchor="middle" class="${i < n ? 'hi' : ''}">${c}</text>`);
    groups.forEach(([len, label], k) => {
      const a = x0 + at * w + 3, z = x0 + (at + len) * w - 3, y = y0 + w + 12 + k * 22;
      s += `<path d="M${a} ${y - 6}V${y}H${z}V${y - 6}"/><text x="${z + 8}" y="${y + 4}" class="gold">${label}</text>`;
      at += len;
    });
    const h = y0 + w + 12 + groups.length * 22;
    if (cursor) { const x = x0 + n * w + w / 2; s += `<text x="${x + 5}" y="${y0 - 6}" text-anchor="end">p[0] ↓</text>`; }
    return `<svg viewBox="0 0 ${x0 * 2 + b.length * w + 150} ${h}" width="${x0 * 2 + b.length * w + 150}">${s}</svg>`;
  },
  // A=0 B=10 C=110 D=111 的樹，左邊標出每一層對應的 c[L]
  tree(l) {
    const node = (x, y) => `<circle cx="${x}" cy="${y}" r="4" class="dim"/>`, leaf = (x, y, ch, code) => `<text x="${x}" y="${y + 5}" text-anchor="middle" class="gold">${ch}</text><text x="${x}" y="${y + 22}" text-anchor="middle">${code}</text>`;
    const edge = (x1, y1, x2, y2, bit) => `<line x1="${x1}" y1="${y1}" x2="${x2}" y2="${y2 - 10}" class="dim"/><text x="${(x1 + x2) / 2 + (bit === '0' ? -10 : 10)}" y="${(y1 + y2) / 2}" text-anchor="middle">${bit}</text>`;
    const lv = (y, L, n) => `<text x="0" y="${y + 5}">c[${L}] = ${n}</text>`;
    return `<svg viewBox="0 0 440 200" width="440">
${node(230, 16)}${edge(230, 16, 160, 66, '0')}${edge(230, 16, 300, 66, '1')}${leaf(160, 66, 'A', '0')}${node(300, 66)}
${edge(300, 66, 240, 116, '0')}${edge(300, 66, 360, 116, '1')}${leaf(240, 116, 'B', '10')}${node(360, 116)}
${edge(360, 116, 310, 166, '0')}${edge(360, 116, 410, 166, '1')}${leaf(310, 166, 'C', '110')}${leaf(410, 166, 'D', '111')}
${lv(66, 1, 1)}${lv(116, 2, 1)}${lv(166, 3, 2)}
</svg>`;
  },
  // copy(data, 2, 5)：每一格都抄往回第 2 格
  copy() {
    const w = 34, x0 = 4, y0 = 40, v = [0, 1, 0, 1, 0, 1, 0];
    let s = '';
    v.forEach((c, i) => {
      const x = x0 + i * w, cls = i < 2 ? '' : ' class="on"';
      s += `<rect x="${x + .5}" y="${y0 + .5}" width="${w - 6}" height="26"${cls}/><text x="${x + (w - 6) / 2}" y="${y0 + 18}" text-anchor="middle" class="${i < 2 ? 'hi' : 'gold'}">${c}</text>`;
      if (i >= 2) { const a = x0 + (i - 2) * w + (w - 6) / 2, b = x + (w - 6) / 2; s += `<path d="M${a} ${y0 - 2}Q${(a + b) / 2} ${y0 - 30} ${b - 3} ${y0 - 4}" class="on"/>`; }
    });
    return `<svg viewBox="0 0 ${x0 * 2 + v.length * w} ${y0 + 32}" width="${x0 * 2 + v.length * w}">${s}</svg>`;
  },
};

const GUIDE = [
  { id:'screen', group:{ zh:'基本', en:'Basics' },
    zh:{ title:'畫面', body:`
${FIG.screen('zh')}
<p><b>data</b>：這一題要送出去的資料。按下 run 之後，你還原的結果會疊在上面：一樣的字變金色，少掉的是紅字加刪除線，多出來的是紅底。</p>
<p><b>symbols</b>：這一題用到的符號。符號表是免費的。</p>
<p><b>encoder</b>：把 data 變成 pack 的程式。不算錢，可以不寫。</p>
<p><b>decoder</b>：把 pack 還原成 data 的程式。要算錢，右邊的數字是每一行花了幾 bits。</p>
<p><b>pack</b>：壓縮後的資料。可以手寫（每個字 8 bits），也可以讓 encoder 產生 0 和 1（每個 1 bit）。</p>
<p><b>size</b> 是 decoder 加 pack，也就是你的分數。<b>targets</b> 是一到三星的門檻，<b>raw</b> 是完全不壓的大小。</p>
<p><b>steps</b> 是 decoder 跑了幾步，不能超過 <b>limit</b>。</p>
<p>有好幾筆 data 的題目，data 上面那排數字切換第幾筆。decoder 只有一支，每一筆各跑一次；每一筆的 pack 不同。</p>` },
    en:{ title:'The screen', body:`
${FIG.screen('en')}
<p><b>data</b>: what this level has to send. After you press run, your result is laid over it: matching characters turn gold, missing ones are struck through in red, extra ones get a red background.</p>
<p><b>symbols</b>: the symbols this level uses. The symbol table is free.</p>
<p><b>encoder</b>: a program that turns data into a pack. It costs nothing and is optional.</p>
<p><b>decoder</b>: a program that turns the pack back into data. It is paid for; the numbers on the right are the bits each line costs.</p>
<p><b>pack</b>: the compressed data. Type it by hand (8 bits per character) or have the encoder produce 0s and 1s (1 bit each).</p>
<p><b>size</b> is decoder plus pack: your score. <b>targets</b> are the one- to three-star marks; <b>raw</b> is the size with no compression at all.</p>
<p><b>steps</b> counts how long the decoder ran; it must stay under <b>limit</b>.</p>
<p>When a level has several data sets, the numbers above data switch between them. There is one decoder, run once per set; each set has its own pack.</p>` } },

  { id:'size', cleared:1,
    zh:{ title:'大小怎麼算', body:`
<p>decoder 不是照字數算，而是照程式的結構算：每個敘述、運算、名字、數字都有自己的價錢。空白、縮排、名字取多長都不影響。</p>
<p>常用的東西便宜：一個 for 3 bits，一個 + 2 bits。名字第一次出現比較貴，之後用越多次越划算。數字大約是位數的兩倍：7 是 7 bits，1000 是 19 bits。字串裡每個字的價錢和 data 的一個字一樣。</p>
<p>手寫的 pack 每個字 8 bits（中文 24）。encoder 產生的 pack 見 encoder 那一頁。</p>
<p>一星：想到一個做法。二星：用對方法。三星：作者找到的最好的解。</p>` },
    en:{ title:'How size is counted', body:`
<p>The decoder isn't priced by its characters but by its structure: every statement, operator, name and number has a price. Spaces, indentation and name length don't matter.</p>
<p>Common things are cheap: a for is 3 bits, a + is 2. A name costs more the first time and gets cheaper the more you reuse it. A number costs about twice its bit length: 7 is 7 bits, 1000 is 19. Each character in a string costs the same as one character of data.</p>
<p>A hand-typed pack costs 8 bits per character (24 for a Chinese one). For an encoder's pack, see the encoder page.</p>
<p>One star: you found a way. Two stars: the right method. Three stars: the best solution the author found.</p>` } },

  { id:'steps', cleared:3,
    zh:{ title:'步數', body:`
<p>每執行一行算 1 步，每做一次運算再加 1 步；數字很大時，每 64 bits 再多 1 步。</p>
<p>上限是為了擋掉「把整份資料當成一個超大整數來算」這種萬用解，一般的寫法碰不到。有好幾筆 data 的題目，是所有筆加起來算。</p>` },
    en:{ title:'Steps', body:`
<p>Each line executed is 1 step and each operation adds 1 more; very large numbers add 1 step per 64 bits.</p>
<p>The limit is there to stop catch-all solutions that treat the whole data as one huge integer. Ordinary programs never get near it. With several data sets, the steps of all of them are added up.</p>` } },

  { id:'write', group:{ zh:'寫程式', en:'Programming' },
    zh:{ title:'第一支 decoder', body:`
<p>程式碼就是 Python 的一小部分。沒寫過 Python 也沒關係，接下來幾頁從頭教。</p>
<p>decoder 跑完時，要留下一個叫 <b>data</b> 的變數，內容和這一題的 data 一模一樣。最簡單的寫法是直接抄一遍：</p>
<pre>data = 'HELLO'</pre>
<p>這樣就過了，只是一點都沒壓縮。要變小，就把資訊放進 <b>pack</b>，讓 decoder 去讀它。</p>
<p>手寫的 pack 是一段文字，decoder 拿到的是字串。例如 pack 寫 <b>937</b>：</p>
<pre>data = 'A' * int(pack)</pre>
<p>int() 把文字「937」變成數字 937，'A' * 937 就是 937 個 A。</p>
<p>有好幾筆 data 時，decoder 對每一筆各跑一次，它不知道現在是第幾筆，只看得到這一筆的 pack。所以 decoder 寫的是「怎麼解」，pack 放的是「這一筆有什麼不同」。手寫的 pack 一行一筆；最前面多一行是每一筆都會讀到的共用部分，可以空著。</p>` },
    en:{ title:'Your first decoder', body:`
<p>The code is just a small part of Python. If you have never written Python, the next few pages teach it from the start.</p>
<p>When the decoder finishes, it must leave a variable called <b>data</b> that is exactly this level's data. The simplest way is to copy it out:</p>
<pre>data = 'HELLO'</pre>
<p>That passes, but it compresses nothing. To get smaller, put the information in the <b>pack</b> and have the decoder read it.</p>
<p>A hand-typed pack is text, and the decoder gets it as a string. Say the pack is <b>937</b>:</p>
<pre>data = 'A' * int(pack)</pre>
<p>int() turns the text "937" into the number 937, and 'A' * 937 is 937 A's.</p>
<p>With several data sets, the decoder runs once per set. It doesn't know which set it is on; it only sees that set's pack. So the decoder says how to decode, and the pack says what is different about each set. A hand-typed pack has one line per set, after a first line that every set reads; that first line may be empty.</p>` } },

  { id:'values',
    zh:{ title:'數字、字串、變數', body:`
<p><b>=</b> 把右邊的值存進左邊的名字：</p>
<pre>n = 3
s = 'AB'</pre>
<p>數字只有整數。<b>+ - *</b> 照常；<b>//</b> 是除完捨去小數，<b>%</b> 是餘數，<b>**</b> 是次方：</p>
<pre>7 // 2    # 3
7 % 2     # 1
2 ** 5    # 32</pre>
<p>字串用引號包起來。<b>+</b> 接起來，<b>*</b> 重複：</p>
<pre>'AB' + 'C'   # 'ABC'
'AB' * 3     # 'ABABAB'</pre>
<p>n += 1 是 n = n + 1 的簡寫，其他運算也一樣。# 後面是註解，不算錢。</p>` },
    en:{ title:'Numbers, strings, variables', body:`
<p><b>=</b> stores the value on the right under the name on the left:</p>
<pre>n = 3
s = 'AB'</pre>
<p>Numbers are whole numbers only. <b>+ - *</b> work as usual; <b>//</b> divides and drops the remainder, <b>%</b> is the remainder, <b>**</b> is a power:</p>
<pre>7 // 2    # 3
7 % 2     # 1
2 ** 5    # 32</pre>
<p>Strings go in quotes. <b>+</b> joins them and <b>*</b> repeats them:</p>
<pre>'AB' + 'C'   # 'ABC'
'AB' * 3     # 'ABABAB'</pre>
<p>n += 1 is short for n = n + 1, and the same works for the other operators. Anything after # is a comment and costs nothing.</p>` } },

  { id:'lists',
    zh:{ title:'list 和索引', body:`
<p>list 是一串值，用方括號寫：</p>
<pre>x = [5, 8, 2]
x[0]       # 5，從 0 開始數
x[-1]      # 2，負數從後面數
len(x)     # 3
x.append(7)   # 接到最後，x 變成 [5, 8, 2, 7]
x[1] = 0      # 改掉第二個</pre>
<p>字串也能用索引取一個字：'ABC'[2] 是 'C'。所以要把數字 0、1 換成字，寫 'AB'[b] 就好。</p>
<p>[0] * 4 是 [0, 0, 0, 0]，用來先準備好一個 list。</p>
<p>data 可以是字串，也可以是 list。list 裡放字（'A'）或數字；數字是 symbols 裡的編號，從 0 開始。</p>` },
    en:{ title:'Lists and indexing', body:`
<p>A list is a row of values in square brackets:</p>
<pre>x = [5, 8, 2]
x[0]       # 5, counting from 0
x[-1]      # 2, negatives count from the end
len(x)     # 3
x.append(7)   # add to the end: x is now [5, 8, 2, 7]
x[1] = 0      # replace the second item</pre>
<p>Indexing works on strings too: 'ABC'[2] is 'C'. So to turn the numbers 0 and 1 into letters, write 'AB'[b].</p>
<p>[0] * 4 is [0, 0, 0, 0], handy for setting up a list in advance.</p>
<p>data may be a string or a list. A list may hold characters ('A') or numbers; a number is a position in symbols, counting from 0.</p>` } },

  { id:'loops',
    zh:{ title:'重複和判斷', body:`
<p>縮排決定哪些行屬於迴圈或 if，一般用 4 個空白。</p>
<p><b>for</b> 走過一串東西；range(n) 是 0 到 n−1：</p>
<pre>data = []
for i in range(3):
    data.append('AB'[i % 2])
# data 是 ['A', 'B', 'A']</pre>
<p><b>while</b> 在條件成立時一直做：</p>
<pre>while n > 0:
    n -= 1</pre>
<p><b>if</b> 判斷；elif、else 接在後面：</p>
<pre>if b == 1:
    data.append('A')
elif n < 3:
    data.append('B')
else:
    data.append('C')</pre>
<p>比較用 == != &lt; &gt; &lt;= &gt;=，再用 and、or、not 組合。break 跳出迴圈，continue 直接進下一圈。</p>` },
    en:{ title:'Repeating and choosing', body:`
<p>Indentation decides which lines belong to a loop or an if; four spaces is usual.</p>
<p><b>for</b> walks through a row of things; range(n) is 0 up to n−1:</p>
<pre>data = []
for i in range(3):
    data.append('AB'[i % 2])
# data is ['A', 'B', 'A']</pre>
<p><b>while</b> repeats as long as a condition holds:</p>
<pre>while n > 0:
    n -= 1</pre>
<p><b>if</b> chooses; elif and else follow it:</p>
<pre>if b == 1:
    data.append('A')
elif n < 3:
    data.append('B')
else:
    data.append('C')</pre>
<p>Compare with == != &lt; &gt; &lt;= &gt;= and combine with and, or, not. break leaves a loop; continue skips to its next round.</p>` } },

  { id:'funcs',
    zh:{ title:'函式', body:`
<p>同一段做很多次，就包成函式。<b>def</b> 定義，<b>return</b> 交回結果：</p>
<pre>def twice(s):
    return s + s

data = twice('AB')   # 'ABAB'</pre>
<p>函式裡不能直接改外面的數字變數，但可以改外面 list 的內容。想記住「讀到第幾個」，就放在一格的 list 裡：</p>
<pre>p = [0]
def next():
    p[0] += 1
    return pack[p[0] - 1]</pre>` },
    en:{ title:'Functions', body:`
<p>When you do the same thing many times, wrap it in a function. <b>def</b> defines it and <b>return</b> hands back the result:</p>
<pre>def twice(s):
    return s + s

data = twice('AB')   # 'ABAB'</pre>
<p>A function can't reassign a number variable from outside, but it can change what is inside an outside list. To remember a position, keep it in a one-item list:</p>
<pre>p = [0]
def next():
    p[0] += 1
    return pack[p[0] - 1]</pre>` } },

  { id:'encoder',
    zh:{ title:'encoder', body:`
<p>手寫的 pack 一個字 8 bits，要真的壓小，就讓 encoder 產生 0 和 1。</p>
<p>encoder 一開始有 <b>data</b>：每個字已經換成 symbols 裡的編號。結束時留下 <b>pack</b>：</p>
<pre>pack = []
for c in data:
    pack.append(c)</pre>
<p>pack 是數字的 list 時，每個數字都用「最大那個數要幾個 bits」來存：只有 0 和 1 就是每個 1 bit，最大是 3 就是每個 2 bits。decoder 拿到的也是同一個 list。</p>
<p>有好幾筆 data 時，encoder 的 data 是每一筆的 list，pack 也要給每一筆一份。</p>` },
    en:{ title:'The encoder', body:`
<p>A hand-typed pack costs 8 bits per character. To really compress, let the encoder produce 0s and 1s.</p>
<p>The encoder starts with <b>data</b>, each character already turned into its position in symbols. It must leave <b>pack</b>:</p>
<pre>pack = []
for c in data:
    pack.append(c)</pre>
<p>When pack is a list of numbers, each number is stored with as many bits as the largest one needs: just 0s and 1s cost 1 bit each, and a largest value of 3 costs 2 bits each. The decoder gets the same list.</p>
<p>With several data sets, the encoder's data is a list of the sets, and pack needs one part per set.</p>` } },

  { id:'lang',
    zh:{ title:'沒有的東西', body:`
<p>內建函式只有 range、len、abs、min、max、int。函式庫有 read、huffman、rice、gamma、copy，用到才算錢。方法只有 <b>.append</b>。</p>
<p>還有位元運算：&lt;&lt; &gt;&gt; &amp; | ^ ~。</p>
<p>不能用：import、class、lambda、try、小數和 /、切片 x[a:b]、dict、set、f-string、print、global，也不能用底線開頭的名字。</p>` },
    en:{ title:'What is missing', body:`
<p>The only built-in functions are range, len, abs, min, max and int. The library has read, huffman, rice, gamma and copy, charged only when used. The only method is <b>.append</b>.</p>
<p>Bit operations are there too: &lt;&lt; &gt;&gt; &amp; | ^ ~.</p>
<p>Not allowed: import, class, lambda, try, decimals and /, slices x[a:b], dict, set, f-strings, print, global, and names that start with an underscore.</p>` } },

  { id:'read', group:{ zh:'讀 bits 和函式庫', en:'Bits and the library' },
    zh:{ title:'讀 pack', body:`
<p>pack 是 0 和 1 的 list 時，用 <b>read(n)</b> 讀下 n 個 bits，當成一個數。每次呼叫都接著上次讀到的地方往後讀：</p>
<pre>n = read(10)        # 先讀長度
data = []
for i in range(n):
    data.append(read(5))</pre>
${FIG.bits('10111001', [[3, 'read(3) = 5'], [2, 'read(2) = 3']], true)}
<p>read 是函式庫的一支，一開始就能用。函式庫不是白送的：用到哪一支，就照它的標準實作收錢，只收一次；跑的步數也和你自己寫一份一樣。read 是 <b>164 bits</b>，實作就是這樣：</p>
<pre>p = [0]
def read(n):
    v = 0
    for i in range(n):
        v += v + pack[p[0]]
        p[0] += 1
    return v</pre>
<p>覺得太貴，可以自己寫一份更省的；自己 def 了 read，就用你的、不收這筆錢。</p>` },
    en:{ title:'Reading the pack', body:`
<p>When the pack is a list of 0s and 1s, <b>read(n)</b> reads the next n bits as one number. Each call carries on where the last one stopped:</p>
<pre>n = read(10)        # read the length first
data = []
for i in range(n):
    data.append(read(5))</pre>
${FIG.bits('10111001', [[3, 'read(3) = 5'], [2, 'read(2) = 3']], true)}
<p>read is part of the library, available from the start. The library isn't free: each function you use is charged once at the size of its standard implementation, and it runs for as many steps as your own copy would. read costs <b>164 bits</b>; this is its implementation:</p>
<pre>p = [0]
def read(n):
    v = 0
    for i in range(n):
        v += v + pack[p[0]]
        p[0] += 1
    return v</pre>
<p>If that is too expensive, write a leaner one: once you def read yourself, yours is used and this charge goes away.</p>` } },

  { id:'lib-huffman',
    zh:{ title:'函式庫：huffman', body:`
<p><b>huffman(c, s)</b> 讀一個 Huffman 碼，回傳符號的編號。碼表用 JPEG 的寫法：c[L] 是碼長 L 的符號有幾個（c[0] 不用），s 是依碼長排好的符號；同樣長的碼照 s 的順序從小排到大。</p>
<pre>c = [0, 1, 1, 2]      # 長 1 的 1 個、長 2 的 1 個、長 3 的 2 個
s = [0, 1, 2, 3]      # A=0  B=10  C=110  D=111
data = []
for i in range(read(10)):
    data.append(huffman(c, s))</pre>
${FIG.tree()}
<p>價錢 <b>302 bits</b>，用到時 read 也要算（它直接用 read 的游標讀 bit，比每次呼叫 read(1) 快）。實作：</p>
<pre>def huffman(c, s):
    v = 0
    k = 0
    for L in range(1, 66):
        v += v + pack[p[0]]
        p[0] += 1
        if v &lt; c[L]:
            return s[k + v]
        v -= c[L]
        k += c[L]</pre>` },
    en:{ title:'Library: huffman', body:`
<p><b>huffman(c, s)</b> reads one Huffman code and returns the symbol's index. The table is written the JPEG way: c[L] is how many symbols have code length L (c[0] is unused), and s lists the symbols in code-length order; codes of the same length go up in the order of s.</p>
<pre>c = [0, 1, 1, 2]      # one of length 1, one of length 2, two of length 3
s = [0, 1, 2, 3]      # A=0  B=10  C=110  D=111
data = []
for i in range(read(10)):
    data.append(huffman(c, s))</pre>
${FIG.tree()}
<p>Costs <b>302 bits</b>; read is charged too (it reads bits straight from read's cursor, which is faster than calling read(1)). Implementation:</p>
<pre>def huffman(c, s):
    v = 0
    k = 0
    for L in range(1, 66):
        v += v + pack[p[0]]
        p[0] += 1
        if v &lt; c[L]:
            return s[k + v]
        v -= c[L]
        k += c[L]</pre>` } },

  { id:'lib-rice',
    zh:{ title:'函式庫：rice', body:`
<p><b>rice(k)</b> 讀一個 Rice 碼：先數有幾個 1（遇到 0 停），這是商 q；再讀 k 個 bits，這是餘數。回傳 q × 2<sup>k</sup> + 餘數。</p>
<pre>rice(2)   # pack 是 1 1 0 0 1 → 2×4 + 1 = 9</pre>
${FIG.bits('11001', [[3, '兩個 1 → q = 2'], [2, '01 = 1']])}
<p>價錢 <b>128 bits</b>，用到時 read 也要算。實作：</p>
<pre>def rice(k):
    q = 0
    while read(1):
        q += 1 &lt;&lt; k
    return q + read(k)</pre>` },
    en:{ title:'Library: rice', body:`
<p><b>rice(k)</b> reads one Rice code: count the 1s until a 0 (that is the quotient q), then read k bits (the remainder). It returns q × 2<sup>k</sup> + remainder.</p>
<pre>rice(2)   # pack 1 1 0 0 1 gives 2×4 + 1 = 9</pre>
${FIG.bits('11001', [[3, 'two 1s → q = 2'], [2, '01 = 1']])}
<p>Costs <b>128 bits</b>; read is charged too. Implementation:</p>
<pre>def rice(k):
    q = 0
    while read(1):
        q += 1 &lt;&lt; k
    return q + read(k)</pre>` } },

  { id:'lib-gamma',
    zh:{ title:'函式庫：gamma', body:`
<p><b>gamma()</b> 讀一個 Elias gamma 碼：先數有幾個 0（遇到 1 停），假設是 z 個；那個 1 和後面 z 個 bits 合起來就是答案。最小是 1。</p>
<pre>gamma()   # pack 是 0 0 1 0 1 → 101 = 5</pre>
${FIG.bits('00101', [[2, '兩個 0 → z = 2'], [3, '101 = 5']])}
<p>價錢 <b>127 bits</b>，用到時 read 也要算。實作：</p>
<pre>def gamma():
    z = 0
    while not read(1):
        z += 1
    return (1 &lt;&lt; z) + read(z)</pre>` },
    en:{ title:'Library: gamma', body:`
<p><b>gamma()</b> reads one Elias gamma code: count the 0s until a 1 (say z of them); that 1 and the next z bits are the number. The smallest value is 1.</p>
<pre>gamma()   # pack 0 0 1 0 1 gives 101 = 5</pre>
${FIG.bits('00101', [[2, 'two 0s → z = 2'], [3, '101 = 5']])}
<p>Costs <b>127 bits</b>; read is charged too. Implementation:</p>
<pre>def gamma():
    z = 0
    while not read(1):
        z += 1
    return (1 &lt;&lt; z) + read(z)</pre>` } },

  { id:'lib-copy',
    zh:{ title:'函式庫：copy', body:`
<p><b>copy(data, back, n)</b>：往回數 back 個，抄 n 個接到 data 後面。n 可以比 back 大，抄到的東西會接著被抄。data 要是 list。</p>
<pre>data = [0, 1]
copy(data, 2, 5)   # data 變成 [0, 1, 0, 1, 0, 1, 0]</pre>
${FIG.copy()}
<p>價錢 <b>107 bits</b>。實作：</p>
<pre>def copy(data, back, n):
    for i in range(n):
        data.append(data[-back])</pre>` },
    en:{ title:'Library: copy', body:`
<p><b>copy(data, back, n)</b> goes back back items and copies n of them onto the end of data. n may be larger than back: what was just copied gets copied again. data must be a list.</p>
<pre>data = [0, 1]
copy(data, 2, 5)   # data becomes [0, 1, 0, 1, 0, 1, 0]</pre>
${FIG.copy()}
<p>Costs <b>107 bits</b>. Implementation:</p>
<pre>def copy(data, back, n):
    for i in range(n):
        data.append(data[-back])</pre>` } },

  { id:'morse', group:{ zh:'小故事', en:'Stories' }, stars:10,
    zh:{ title:'為什麼 E 只有一個點', body:`
<p>1830 年代設計電碼的時候，據說 Alfred Vail 跑去報社的印刷廠，數鉛字盤裡每個字母各有幾個。鉛字越多的字母越常用，就給越短的碼：E 是一個點，Q 是「— — · —」。</p>
<p>一百多年後，Huffman 證明了怎麼分配才會最短。</p>` },
    en:{ title:'Why E is a single dot', body:`
<p>When the telegraph code was designed in the 1830s, Alfred Vail is said to have visited a newspaper's print shop and counted how many pieces of type it kept for each letter. The more type, the more common the letter, and the shorter its code: E is one dot, Q is dash dash dot dash.</p>
<p>More than a century later, Huffman proved how to assign codes so the total is as short as possible.</p>` } },

  { id:'lz', stars:20,
    zh:{ title:'往回抄', body:`
<p>1977 年，Abraham Lempel 和 Jacob Ziv 發表了一個想法：遇到前面出現過的東西，就只寫「往回幾個字、抄幾個字」。今天的 zip、gzip、PNG 用的都還是它的後代。</p>` },
    en:{ title:'Copy from before', body:`
<p>In 1977 Abraham Lempel and Jacob Ziv published an idea: when something has appeared before, just write "go back this far, copy this many". zip, gzip and PNG still use its descendants today.</p>` } },

  { id:'shannon', stars:35,
    zh:{ title:'猜下一個字', body:`
<p>1951 年，Claude Shannon 讓人一個字一個字地猜一段英文，記下每次要猜幾次才猜中。他由此估計：英文每個字母大約只帶 1 bit 的資訊，遠少於存一個字母用的 8 bits。</p>
<p>猜得越準，要說的就越少。</p>` },
    en:{ title:'Guess the next letter', body:`
<p>In 1951 Claude Shannon had people guess a passage of English one letter at a time and recorded how many guesses each letter took. From that he estimated that each letter of English carries only about 1 bit of information, far less than the 8 bits used to store it.</p>
<p>The better you guess, the less you have to say.</p>` } },

  { id:'hutter', stars:50,
    zh:{ title:'壓縮就是智慧', body:`
<p>2006 年，Marcus Hutter 設了一個獎：把一段 100 MB 的維基百科壓得越小，獎金越多。他的理由是：要把文字壓到非常小，就得真的懂它在說什麼。「壓縮就是智慧」常被用來概括這個想法。</p>` },
    en:{ title:'Compression is intelligence', body:`
<p>In 2006 Marcus Hutter set up a prize: the smaller you compress a 100 MB slice of Wikipedia, the more you win. His reasoning: to compress text that far, you have to actually understand what it says. "Compression is intelligence" is the usual short form of that idea.</p>` } },
];
