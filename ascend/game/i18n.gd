extends RefCounted
# Chinese source strings are the message ids; untranslated ids fall back to Chinese.

const SETTINGS := "user://settings.cfg"
const LOCALES := ["zh_TW", "en"]

const EN := {
	# HUD and menus
	"躍遷": "Leap",
	"再玩": "Play again",
	"成長": "Grow",
	"返回": "Back",
	"暫停": "Paused",
	"繼續遊戲": "Resume",
	"跳關": "Jump to series",
	"離開遊戲": "Quit",
	"音樂：開": "Music: On",
	"音樂：關": "Music: Off",
	"音效：開": "Sound effects: On",
	"音效：關": "Sound effects: Off",
	"數列詳情": "Series details",
	"空白鍵": "Space",
	"整局完成度": "Run progress",
	"成長，餘額 %s，整局第 %d / %d 系": "Grow, balance %s, series %d / %d",
	"躍遷，扣除 %s": "Leap, costs %s",
	"躍遷將跳過%s": "Leap skips %s",
	"躍遷至 %s　·　扣除 %s": "Leap to %s  ·  costs %s",
	"　·　已解鎖": "  ·  unlocked",
	"　·　餘額不足": "  ·  balance too low",
	"本系 %d / %d 下%s": "This series %d / %d steps%s",
	"本系跨過 %s 可跳過下一系": "Pass %s in this series to skip the next one",
	"上系 %s　%s": "Previous: %s  %s",
	"畫面數字以 10 為底取近似值；10↑↑h 是 h 層高的 10 次方塔，多一個 ↑ 就多一層疊代；f[α](n) 是快速成長階層第 α 層在第 n 步，α 愈大長得愈快。": "On-screen numbers are base-10 approximations; 10↑↑h is a tower of h tens, and each extra ↑ iterates the one before; f[α](n) is level α of the fast-growing hierarchy at step n, and a larger α grows faster.",
	# Balance details
	"P 是上系紀錄。每一下，圖的頂點額度再加 1。": "P is the previous series' record. Each step adds 1 to the graph's vertex budget.",
	"1 + %d×[%d 為質數]": "1 + %d×[%d is prime]",
	"起始餘額 1 元": "Starting balance 1",
	"再加本系新增量 %s": "Plus this series' gain %s",
	"本下新增量 = %s": "This step's gain = %s",
	"躍遷價 = %s": "Leap price = %s",
	"%s：支付 %s，餘留 %s": "%s: paid %s, kept %s",
	"用上一系需點 %d 下": "The previous series would need %d taps",
	"用費波那契需點 %d 下": "Fibonacci would need %d taps",
	"用費波那契約需點 %d 下": "Fibonacci would need about %d taps",
	# Series titles
	"多邊形逼近 π": "Polygons approach π",
	"調和加法": "Harmonic sum",
	"根號分之一": "One over root",
	"Golomb 紙帶": "Golomb tape",
	"正弦加法": "Sine sum",
	"對數當加量": "Logarithmic gains",
	"三角數爆發": "Triangular bursts",
	"Rule 90 亮點": "Rule 90",
	"質數步獎勵": "Prime step bonus",
	"圓內亮格": "Lattice points in a circle",
	"一維雪崩": "1D sandpile",
	"正方形積木包": "Square block packs",
	"積木分堆": "Partitions",
	"平面分割": "Plane partitions",
	"斐波那契": "Fibonacci",
	"固定翻倍": "Doubling",
	"接上 π 的下一位": "Next digit of π",
	"排列所有物件": "Permutations",
	"點的連線組合": "Labeled graphs",
	"連續平方": "Repeated squaring",
	"次方逐下加一": "Rising powers",
	"舊值變指數": "Value as exponent",
	"塔高翻倍": "Doubling tower height",
	"用塔決定塔高": "Towers set tower height",
	"三支箭頭": "Three arrows",
	"四支箭頭": "Four arrows",
	"五支箭頭": "Five arrows",
	"六支箭頭": "Six arrows",
	"箭頭數可變": "Variable arrows",
	"葛立恆式回灌": "Graham-style feedback",
	"Conway 四項鏈": "Conway four-term chain",
	"Bowers 巢狀陣列": "Bowers nested arrays",
	"TREE 樹序列": "TREE sequences",
	"SSCG 圖序列": "SSCG graph sequences",
	"忙碌海狸": "Busy Beaver",
	"最後一聲的海狸": "Beeping Busy Beaver",
	"二階預言機海狸": "Second-order oracle beaver",
	"Rayo 的定義預算": "Rayo's naming budget",
	# Series rules
	"把圓弧平分，邊數翻倍。分數是路徑長 ÷ 兩倍直徑。": "Bisect each arc, doubling the sides. The score is path length ÷ twice the diameter.",
	"向前讀一格。紙帶第 n 格也告訴你 n 總共出現幾次。": "Read one cell ahead. Cell n of the tape also tells how many times n appears.",
	"加下一個步數的二進位位數。": "Add the number of binary digits in the next step.",
	"每下加 1。踩到三角數時，再加當前步數。": "Add 1 each step. On a triangular number, also add the current step.",
	"加一排像素。左右鄰格恰有一格亮時，這一格才亮。": "Add a row of pixels. A cell lights only when exactly one neighbour above is lit.",
	"先加 1。下一個步數若是質數，再加這個步數。": "Add 1. If the next step is prime, also add that step.",
	"在原點加一粒。滿兩粒就向左右各丟一粒。每次倒塌再加 1 分。": "Drop a grain at the origin. Two grains topple one each to the left and right. Each topple scores 1 more.",
	"把最後兩項相加。": "Add the last two terms.",
	"複製目前的全部。": "Copy everything you have.",
	"把整個舊值平方。": "Square the whole old value.",
	"仍然蓋 2 指數塔，這一下把高度翻倍。": "Still a tower of 2s; this step doubles its height.",
	"內塔加高一層。把內塔的值當成外塔的高度。": "The inner tower gains a level. Its value becomes the outer tower's height.",
	"把整個舊值當成新指數塔的高度。": "Use the whole old value as the height of a new power tower.",
	"第三格加一。最後一格固定為 3，遞迴決定要回灌幾次。": "Add one to the third entry. The last entry stays 3; recursion decides how often to feed back.",
	"下一下加 1/%d。": "The next step adds 1/%d.",
	"下一下加 1/√%d。": "The next step adds 1/√%d.",
	"下一下加 %d。八下走完一輪。": "The next step adds %d. Eight steps make one cycle.",
	"半徑 %d → %d，重數圓內和圓周上的格點。": "Radius %d → %d; recount the lattice points inside and on the circle.",
	"%d → %d 塊，只准用 1、4、9、16…塊一包。": "%d → %d blocks, packed only in 1, 4, 9, 16… blocks.",
	"每下加一塊，計算不分順序的拆法。3 塊有 3 種，4 塊有 5 種。積木多時只畫部分拆法。": "Each step adds a block; count the unordered ways to split them. 3 blocks split 3 ways, 4 blocks 5 ways. With many blocks only some splits are drawn.",
	"%d → %d 塊，排列成兩個方向都不升高的地形。": "%d → %d blocks, stacked into terrain that never rises in either direction.",
	"舊值乘 10，接上下一位 %s。": "Multiply by 10 and append the next digit, %s.",
	"舊值乘 10，接上 π 的下一位。": "Multiply by 10 and append the next digit of π.",
	"末兩項相加。目前約 %s": "Add the last two terms. Now about %s",
	"把目前的全部翻倍。目前約 %s": "Double everything you have. Now about %s",
	"下一個物件可插進每個舊排列的 %d 個位置。": "The next object can go into any of %d places in each old arrangement.",
	"每個點都能分辨。任兩個不同的點可連一條無向線，空圖也算。已有 %d 個點，下一點帶來 %d 條候選線，每條可獨立選擇。v 個點共有 2^(v(v−1)/2) 種連法。": "Every point is distinguishable. Any two distinct points may share one undirected edge; the empty graph counts. With %d points, the next brings %d candidate edges, each chosen independently. v points give 2^(v(v−1)/2) graphs.",
	"舊值取 %d 次方。下一個次方本身也加一。": "Raise the old value to the power %d. The next exponent also goes up by one.",
	"舊值變成 2 的指數。塔高 %d → %d。": "The old value becomes an exponent of 2. Tower height %d → %d.",
	"右參數 %d → %d。把 %d 箭頭當成可反覆套用的操作。": "Right argument %d → %d. Treat %d arrows as an operation applied repeatedly.",
	"兩端固定是 3，箭頭數 %d → %d。": "Both ends stay 3; arrows %d → %d.",
	"下一項是 G(64)，也就是葛立恆數。": "The next term is G(64), Graham's number.",
	"把整個舊結果當作下一項的箭頭數。": "Use the whole old result as the next term's arrow count.",
	"H(m) 是 m 個 3 的 Bowers 陣列。下一下從 H(2) 換成 H(H(3))。": "H(m) is the Bowers array of m 3s. The next step goes from H(2) to H(H(3)).",
	"把內層陣列 H(%d) 變成 H(%d)。它的值決定外層要放幾個 3。": "Turn the inner array H(%d) into H(%d). Its value sets how many 3s the outer array holds.",
	"種子 %d → %d，計算反覆換底再減一，幾步才會歸零。": "Seed %d → %d; count how many bump-the-base-and-subtract-one steps reach zero.",
	"顏色 %d → %d。數前樹無法保色且保共同祖先地嵌入後樹的最長序列。": "Colours %d → %d. Count the longest tree sequence where no earlier tree embeds into a later one, preserving colours and common ancestors.",
	"頂點額度加一。數前圖無法拓撲嵌入後圖的最長序列，每個頂點最多三條邊。": "Vertex budget +1. Count the longest graph sequence where no earlier graph topologically embeds into a later one, with at most three edges per vertex.",
	"讓四狀態的冠軍機器再走一格。它會在第 107 下停。": "Run the four-state champion machine one more step. It halts at step 107.",
	"把額度增為 5 個狀態，揭曉五狀態的已證紀錄。": "Raise the budget to 5 states and reveal the proven five-state record.",
	"額度增加到六個狀態。已證 BB(6) 大於 2 ↑↑↑ 5。": "Raise the budget to six states. BB(6) is proven greater than 2 ↑↑↑ 5.",
	"多允許一個狀態。保留所有停機機器中的最長時間這個定義式。": "Allow one more state. The definition stays: the longest running time among all halting machines.",
	"狀態 %d → %d。不必停機，只比最後一次發聲有多晚。": "States %d → %d. Machines need not halt; only the time of the last beep counts.",
	"狀態 %d → %d。機器可以查詢一階預言機海狸。": "States %d → %d. Machines may query the first-order oracle beaver.",
	"用一階集合論的標準語意定義數。最多用 %d → %d 個符號，取大於每個可唯一指定之自然數的最小自然數。": "Define numbers in first-order set theory under standard semantics. With at most %d → %d symbols, take the least natural number greater than every uniquely definable one.",
	# Series values
	"Σ 1/%s（k = 1…%d）": "Σ 1/%s (k = 1…%d)",
	"24 × ⌊%d/8⌋ + 前 %d 項加量": "24 × ⌊%d/8⌋ + first %d gains",
	"Σ (1 + ⌊log₂ k⌋)（k = 1…%d）": "Σ (1 + ⌊log₂ k⌋) (k = 1…%d)",
	"%d + Σ Tₖ（Tₖ ≤ %d）": "%d + Σ Tₖ (Tₖ ≤ %d)",
	"Σ 2^popcount(k)（k = 0…%d）": "Σ 2^popcount(k) (k = 0…%d)",
	"%d + Σ p（p 為質數，p ≤ %d）": "%d + Σ p (p prime, p ≤ %d)",
	"格點數（r = %d）": "Lattice points (r = %d)",
	"%d + Σ k²（k = 1…⌊%d/2⌋）": "%d + Σ k² (k = 1…⌊%d/2⌋)",
	"平方分割(%d)": "SquarePartitions(%d)",
	"%s…%s（%d 位）": "%s…%s (%d digits)",
}

static var _registered := false

static func apply(locale: String) -> void:
	if not _registered:
		var english := Translation.new()
		english.locale = "en"
		# Godot falls back to English for a locale with no table, so Chinese gets an identity table.
		var chinese := Translation.new()
		chinese.locale = "zh"
		for id: String in EN:
			english.add_message(id, EN[id])
			chinese.add_message(id, id)
		TranslationServer.add_translation(english)
		TranslationServer.add_translation(chinese)
		_registered = true
	TranslationServer.set_locale(locale)

static func saved() -> String:
	var config := ConfigFile.new()
	config.load(SETTINGS)
	var locale := String(config.get_value("game", "locale", ""))
	if locale in LOCALES:
		return locale
	return "zh_TW" if OS.get_locale_language() == "zh" else "en"

static func save(locale: String) -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS)
	config.set_value("game", "locale", locale)
	config.save(SETTINGS)

static func music_on() -> bool:
	var config := ConfigFile.new()
	config.load(SETTINGS)
	return bool(config.get_value("game", "music", true))

static func save_music(on: bool) -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS)
	config.set_value("game", "music", on)
	config.save(SETTINGS)

static func sfx_on() -> bool:
	var config := ConfigFile.new()
	config.load(SETTINGS)
	return bool(config.get_value("game", "sfx", true))

static func save_sfx(on: bool) -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS)
	config.set_value("game", "sfx", on)
	config.save(SETTINGS)

static func t(id: String) -> String:
	return String(TranslationServer.translate(id))
