extends RefCounted

const GOLD := Color("#d9c58b")
const WHITE := Color("#e9e6dd")
const GRAY := Color("#8a8678")
const EDGE := Color("#625744")
const SHADE := Color("#383125")
const LateMachines = preload("res://late_machines.gd")


static func tap_ms(key: String) -> float:
	match key:
		"graham": return GRAHAM_MS
		"conway": return CONWAY_MS
		"bowers": return BOWERS_MS
		"fast_goodstein": return FAST_GOODSTEIN_MS
		"tree": return TREE_MS
		"sscg": return LateMachines.tap_ms(key)
		"busy_beaver": return LateMachines.tap_ms(key)
		"beeping_beaver": return LateMachines.tap_ms(key)
		"oracle_beaver": return LateMachines.tap_ms(key)
		"rayo": return LateMachines.tap_ms(key)
	return 130.0


static func draw(p, key: String, n: int, phase: float, machine: Dictionary) -> void:
	match key:
		"graham": _graham(p, n, phase, machine)
		"conway": _conway(p, n, phase, machine)
		"bowers": _bowers(p, n, phase, machine)
		"fast_goodstein": _fast_goodstein(p, n, phase, machine)
		"tree": _tree(p, n, phase, machine)
		"sscg": LateMachines.draw(p, key, n, phase, machine)
		"busy_beaver": LateMachines.draw(p, key, n, phase, machine)
		"beeping_beaver": LateMachines.draw(p, key, n, phase, machine)
		"oracle_beaver": LateMachines.draw(p, key, n, phase, machine)
		"rayo": LateMachines.draw(p, key, n, phase, machine)


# Age ramp shared by stages 29-33: gold (newest) -> white -> gray -> edge.
static func _seq_ink(age: float, a: float = 1.0) -> Color:
	var c: Color
	if age <= 1.0:
		c = GOLD.lerp(WHITE, age)
	elif age <= 2.0:
		c = WHITE.lerp(GRAY, age - 1.0)
	else:
		c = GRAY.lerp(EDGE, clampf((age - 2.0) * 0.5, 0.0, 1.0))
	return Color(c, a)


# --- 29 graham: each layer's count is the whole previous result -------------
# F_n = a new top bar over four copies of F_(n-1). A tap shrinks the old whole
# into one of the four slots; its copies slide out beside it.
const GRAHAM_MS := 280.0
const GRAHAM_W := 46.0
const GRAHAM_TOP := 6.0


static func _graham(p, n: int, phase: float, _machine: Dictionary) -> void:
	if n <= 0:
		_graham_fig(p, 0, 36.0, GRAHAM_TOP, GRAHAM_W, 1.0, 0.0)
		return
	var e: float = clampf(phase, 0.0, 1.0)
	for i: int in range(4):
		var sx: float = (float(i) - 1.5) * 0.25 * GRAHAM_W
		_graham_fig(p, n - 1, 36.0 + sx * e, GRAHAM_TOP + 4.4 * e, lerpf(GRAHAM_W, 0.23 * GRAHAM_W, e), lerpf(1.0, 0.6, e), e)
	_graham_bar(p, 36.0, GRAHAM_TOP, GRAHAM_W, 3.0 * e, mini(n + 1, 12), _seq_ink(0.0))


static func _graham_fig(p, d: int, cx: float, top: float, w: float, vs: float, age: float) -> void:
	if w < 1.3:
		p.box(cx - w * 0.5, top, w, maxf(0.5, 3.0 * vs), _seq_ink(age + 1.0))
		return
	_graham_bar(p, cx, top, w, 3.0 * vs, mini(d + 1, 12), _seq_ink(age))
	if d <= 0:
		return
	for i: int in range(4):
		_graham_fig(p, d - 1, cx + (float(i) - 1.5) * w * 0.25, top + 4.4 * vs, w * 0.23, vs * 0.6, age + 1.0)


static func _graham_bar(p, cx: float, top: float, w: float, h: float, cells: int, ink: Color) -> void:
	if h < 0.05:
		return
	var gap: float = minf(0.3, w * 0.02)
	var cw: float = (w - gap * float(cells - 1)) / float(cells)
	if cells == 1 or cw < 0.4:
		p.box(cx - w * 0.5, top, w, h, ink)
		return
	for i: int in range(cells):
		p.box(cx - w * 0.5 + float(i) * (cw + gap), top, cw, h, ink)


# --- 30 conway: three petals, each a whole copy of the last figure ----------
# C_n = a centre dot with three C_(n-1) petals. A tap shrinks the old whole
# into a petal; the ring turns a little with every layer.
const CONWAY_MS := 300.0
const CONWAY_S := 11.0
const CONWAY_TWIST := 0.33


static func _conway(p, n: int, phase: float, _machine: Dictionary) -> void:
	if n <= 0:
		_conway_fig(p, 0, Vector2(36.0, 12.5), CONWAY_S, 0.0)
		return
	var e: float = clampf(phase, 0.0, 1.0)
	var c: Vector2 = Vector2(36.0, 12.5)
	for i: int in range(3):
		var off: Vector2 = Vector2.from_angle(float(n) * CONWAY_TWIST + float(i) * TAU / 3.0 - PI * 0.5) * 0.62 * CONWAY_S * e
		p.stroke(c, c + off, EDGE)
		_conway_fig(p, n - 1, c + off, lerpf(CONWAY_S, 0.42 * CONWAY_S, e), e)
	p.dot(c.x, c.y, _seq_ink(0.0), 0.14 * CONWAY_S * (0.3 + 0.7 * e))


static func _conway_fig(p, d: int, c: Vector2, s: float, age: float) -> void:
	var r: float = maxf(0.35, 0.14 * s)
	if d > 0 and s >= 1.4:
		for i: int in range(3):
			var q: Vector2 = c + Vector2.from_angle(float(d) * CONWAY_TWIST + float(i) * TAU / 3.0 - PI * 0.5) * 0.62 * s
			p.stroke(c, q, _seq_ink(age + 2.0))
			_conway_fig(p, d - 1, q, s * 0.42, age + 1.0)
	p.dot(c.x, c.y, _seq_ink(age), r)


# --- 31 bowers: arrays nested one dimension deeper ---------------------------
# B_n = three B_(n-1) side by side, alternating along x and y, so the
# figure is a 3x3x3... dust. A tap folds the old whole into the middle cell.
const BOWERS_MS := 300.0
const BOWERS_RECT := Rect2(14.0, 5.0, 44.0, 15.0)


static func _bowers(p, n: int, phase: float, _machine: Dictionary) -> void:
	if n <= 0:
		_bowers_fig(p, 0, BOWERS_RECT, 0.0)
		return
	var e: float = clampf(phase, 0.0, 1.0)
	var slots: Array[Rect2] = _bowers_slots(n, BOWERS_RECT)
	for i: int in [0, 2, 1]:
		_bowers_fig(p, n - 1, _bowers_lerp(BOWERS_RECT, slots[i], e), e if i == 1 else 0.0)


static func _bowers_lerp(a: Rect2, b: Rect2, t: float) -> Rect2:
	return Rect2(a.position.lerp(b.position, t), a.size.lerp(b.size, t))


static func _bowers_slots(d: int, r: Rect2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for i: int in range(3):
		if d % 2 == 1:
			var g: float = r.size.x * 0.06
			var cw: float = (r.size.x - 2.0 * g) / 3.0
			out.append(Rect2(r.position.x + float(i) * (cw + g), r.position.y, cw, r.size.y))
		else:
			var g2: float = r.size.y * 0.08
			var ch: float = (r.size.y - 2.0 * g2) / 3.0
			out.append(Rect2(r.position.x, r.position.y + float(i) * (ch + g2), r.size.x, ch))
	return out


static func _bowers_fig(p, d: int, r: Rect2, age: float) -> void:
	if d <= 0 or minf(r.size.x, r.size.y) < 0.9:
		p.box(r.position.x, r.position.y, r.size.x, r.size.y, _seq_ink(age))
		return
	var slots: Array[Rect2] = _bowers_slots(d, r)
	for i: int in range(3):
		_bowers_fig(p, d - 1, slots[i], age + (1.0 if i == 1 else 0.0))


# --- 32 fast_goodstein: the hereditary base-2 tree of the seed ---------------
# The seed n+1 is written as a tree: one branch per set bit, each branch the
# tree of its exponent. Adding one carries through it; new branches are gold.
const FAST_GOODSTEIN_MS := 280.0


static func _fast_goodstein(p, n: int, phase: float, _machine: Dictionary) -> void:
	var e: float = 1.0 if n <= 0 else clampf(phase, 0.0, 1.0)
	var old_t: Dictionary = _fg_screen(maxi(n, 0))
	var new_t: Dictionary = _fg_screen(maxi(n, 0) + 1)
	var keys: Array = new_t.keys()
	for k in old_t.keys():
		if not new_t.has(k):
			keys.append(k)
	var pos: Dictionary = {}
	var ink: Dictionary = {}
	for k in keys:
		var a: Vector2 = _fg_anchor(old_t, k)
		var b: Vector2 = _fg_anchor(new_t, k)
		pos[k] = a.lerp(b, e)
		if not old_t.has(k):
			ink[k] = Color(GOLD, e)
		elif not new_t.has(k):
			ink[k] = Color(GRAY, 1.0 - e)
		else:
			ink[k] = GRAY
	for k in keys:
		var par: String = (new_t[k][1] if new_t.has(k) else old_t[k][1])
		if par != "":
			p.stroke(pos[par], pos[k], Color(ink[k], 0.7 * ink[k].a))
	for k in keys:
		p.dot(pos[k].x, pos[k].y, ink[k], 1.0 if k != "r" else 1.3)


# Screen positions of every node of seed k: key -> [Vector2, parent key].
static func _fg_screen(k: int) -> Dictionary:
	var raw: Dictionary = {}
	var w: float = _fg_layout(k, "r", "", 0, 0.0, raw)
	var depth: int = 0
	for key in raw:
		depth = maxi(depth, int(raw[key][0].y))
	var sx: float = minf(3.4, 62.0 / maxf(w, 1.0))
	var sy: float = minf(5.0, 20.0 / maxf(float(depth), 1.0))
	var out: Dictionary = {}
	for key in raw:
		var v: Vector2 = raw[key][0]
		out[key] = [Vector2(36.0 + (v.x - 0.5 * w) * sx, 22.5 - v.y * sy), raw[key][1]]
	return out


static func _fg_layout(v: int, key: String, parent: String, depth: int, x0: float, out: Dictionary) -> float:
	var kids: Array[int] = []
	var t: int = v
	var b: int = 0
	while t > 0:
		if (t & 1) == 1:
			kids.append(b)
		t >>= 1
		b += 1
	if kids.is_empty():
		out[key] = [Vector2(x0 + 0.5, float(depth)), parent]
		return 1.0
	var x: float = x0
	for kid: int in kids:
		x += _fg_layout(kid, key + "." + str(kid), key, depth + 1, x, out)
	out[key] = [Vector2((x0 + x) * 0.5, float(depth)), parent]
	return x - x0


static func _fg_anchor(tree: Dictionary, key: String) -> Vector2:
	var k: String = key
	while not tree.has(k):
		k = k.substr(0, k.rfind("."))
	return tree[k][0]


# --- 33 tree: a sequence of trees that has to keep lengthening --------------
# Tree j has at most j nodes and may not embed in a later tree. The sequence
# spirals out from the centre; every tap adds a far longer stretch of it and
# the camera pulls back until the trees are specks.
const TREE_MS := 360.0
const TREE_AX := 32.0
const TREE_AY := 10.5


static func _tree_count(n: int) -> float:
	return 1.0 if n <= 0 else 3.0 * pow(5.0, float(mini(n, 10) - 1))


static func _tree(p, n: int, phase: float, _machine: Dictionary) -> void:
	var c_cur: float = _tree_count(n)
	var c_prev: float = _tree_count(n - 1) if n > 0 else 1.0
	var e: float = 1.0 if n <= 0 else clampf(phase, 0.0, 1.0)
	var c: float = lerpf(c_prev, c_cur, e)
	var gap: float = sqrt(PI * TREE_AX * TREE_AY / c)
	var stride: int = maxi(1, ceili(c / 900.0))
	var j: int = 1
	while float(j) <= c:
		var rho: float = sqrt(float(j - 1) / c)
		var th: float = float(j) * 2.399963
		var at: Vector2 = Vector2(36.0 + TREE_AX * rho * cos(th), 12.5 + TREE_AY * rho * sin(th))
		var age: float = 0.0 if float(j) > c_prev else 1.0 + 1.6 * (1.0 - float(j) / c_prev)
		var g: float = clampf(c - float(j) + 1.0, 0.0, 1.0)
		_tree_glyph(p, j, at, gap, g, _seq_ink(age))
		j += stride


static func _tree_glyph(p, j: int, at: Vector2, gap: float, g: float, ink: Color) -> void:
	if gap < 2.2:
		var w: float = minf(1.2, maxf(0.5, gap * 0.55)) * g
		p.box(at.x - w * 0.5, at.y - w * 0.5, w, w, ink)
		return
	var s: float = minf(gap * 0.35, 3.2) * g
	var h: int = (j * 2654435761) & 0x7fffffff
	var m: int = 1 + (h >> 5) % mini(j, 5)
	var pts: Array[Vector2] = [at + Vector2(0.0, 0.6 * s)]
	for i: int in range(1, m):
		var par: Vector2 = pts[(h >> (3 * i)) % i]
		var q: Vector2 = par + Vector2(float(((h >> (7 + 2 * i)) % 3) - 1) * 0.9 * s, -0.9 * s)
		p.stroke(par, q, Color(ink, 0.7 * ink.a))
		pts.append(q)
	for q: Vector2 in pts:
		p.dot(q.x, q.y, ink, maxf(0.3, s * 0.28))
