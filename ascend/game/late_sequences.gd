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


# --- 29 graham: each layer's arrow count is the whole layer below ------------
# A stack of bands, one per layer. A band is a row of up-chevrons (one per
# arrow); its chevron count is three times the one below, so every chevron of
# the layer below becomes three. A tap slides a new band in on top as the
# stack scrolls down; the new chevrons spread out of their parents.
const GRAHAM_MS := 320.0
const GRAHAM_PITCH := 2.6
const GRAHAM_ROW := 2.6
const GRAHAM_ROWS := 4


# View rect in diagram units (the diagram grid is only the centred 72x25 part).
static func _view(p) -> Rect2:
	return Rect2((p.bounds.position - p.origin) / p.unit, p.bounds.size / p.unit)


# Displayed chevron count per row and rows of layer k.
static func _graham_shape(k: int, per_row: int) -> Vector2i:
	var m: int = 3 * int(pow(3.0, float(mini(k, 7))))
	var rows: int = mini(ceili(float(m) / float(per_row)), GRAHAM_ROWS)
	return Vector2i(mini(m, per_row), rows)


static func _graham_h(k: int, per_row: int) -> float:
	return float(_graham_shape(k, per_row).y) * GRAHAM_ROW + 1.8


static func _graham_x(k: int, j: int, cx: float, per_row: int) -> Vector2:
	var s: Vector2i = _graham_shape(k, per_row)
	var m: int = mini(3 * int(pow(3.0, float(mini(k, 7)))), s.x * s.y)
	var row: int = j / s.x
	var cnt: int = mini(s.x, m - row * s.x)
	return Vector2(cx + (float(j % s.x) - float(cnt - 1) * 0.5) * GRAHAM_PITCH, float(row) * GRAHAM_ROW)


static func _graham(p, n: int, phase: float, _machine: Dictionary) -> void:
	var e: float = 1.0 if n <= 0 else clampf(phase, 0.0, 1.0)
	var v: Rect2 = _view(p)
	var cx: float = v.get_center().x
	var per_row: int = maxi(1, int(v.size.x * 0.94 / GRAHAM_PITCH))
	var y: float = v.position.y + 3.0 - _graham_h(n, per_row) * (1.0 - e)
	for k: int in range(n, -1, -1):
		if y > v.end.y:
			break
		var s: Vector2i = _graham_shape(k, per_row)
		var m: int = mini(3 * int(pow(3.0, float(mini(k, 7)))), s.x * s.y)
		var fresh: bool = k == n and n > 0
		var age: float = 0.0 if k == n else float(n - k) - (1.0 - e)
		var ink: Color = _seq_ink(age, e if fresh else 1.0)
		for j: int in range(m):
			var at: Vector2 = _graham_x(k, j, cx, per_row)
			var x: float = at.x
			if fresh:
				x = lerpf(_graham_x(k - 1, mini(j / 3, per_row * GRAHAM_ROWS - 1), cx, per_row).x, x, e)
			var top: float = y + at.y
			if top > v.end.y or top < v.position.y - GRAHAM_ROW:
				continue
			p.stroke(Vector2(x - 0.95, top + 1.8), Vector2(x, top), ink)
			p.stroke(Vector2(x, top), Vector2(x + 0.95, top + 1.8), ink)
		y += _graham_h(k - 1, per_row) if k > 0 else 0.0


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


# --- 31 bowers: arrays inside arrays ------------------------------------------
# An array is a container of three slots; the middle slot holds the next array,
# and the axis alternates with each level (one more dimension). The camera
# stays on the newest array: a tap zooms in and the old whole becomes the
# surrounding container, its two plain entries flanking the new level.
const BOWERS_MS := 340.0
const BOWERS_SLOT := 0.8 / 3.0
const BOWERS_CROSS := 0.9
const BOWERS_DEPTH := 7


static func _bowers(p, n: int, phase: float, _machine: Dictionary) -> void:
	var e: float = 1.0 if n <= 0 else clampf(phase, 0.0, 1.0)
	var v: Rect2 = _view(p)
	var c: Vector2 = v.get_center()
	var top: Vector2 = Vector2(v.size.x * 0.13, v.size.y * 0.2)
	var j0: int = maxi(0, n - BOWERS_DEPTH)
	# Level sizes with the newest array at `top`; outer levels widen along their own axis.
	var t: Array[Vector2] = []
	t.resize(n + 1)
	t[n] = top
	for j: int in range(n - 1, j0 - 1, -1):
		t[j] = t[j + 1] / Vector2(BOWERS_CROSS, BOWERS_CROSS)
		t[j][j % 2] = t[j + 1][j % 2] / BOWERS_SLOT
	# A tap starts with level n-1 filling the view slot and zooms to level n.
	var back: Vector2 = Vector2.ONE
	if n > 0:
		back = Vector2(pow(top.x / t[n - 1].x, 1.0 - e), pow(top.y / t[n - 1].y, 1.0 - e))
	for j: int in range(j0, n + 1):
		var s: Vector2 = t[j] * back
		var a: int = j % 2
		p.box(c.x - s.x * 0.5, c.y - s.y * 0.5, s.x, s.y, SHADE.darkened(0.25 * float(j % 2)))
		var age: float = 0.0 if j == n else float(n - j) - (1.0 - e)
		var ink: Color = _seq_ink(age)
		var em: float = e if (j == n and n > 0) else 1.0
		var step: float = s[a] * (BOWERS_SLOT + 0.05) * em
		for i: int in [-1, 1]:
			var cs: Vector2 = Vector2(s.x, s.y) * BOWERS_CROSS
			cs[a] = s[a] * BOWERS_SLOT * em
			var o: Vector2 = c
			o[a] += float(i) * step
			p.box(o.x - cs.x * 0.5, o.y - cs.y * 0.5, cs.x, cs.y, ink)
		if j == n:
			var mid: Vector2 = s * BOWERS_CROSS
			mid[a] = lerpf(s[a], s[a] * BOWERS_SLOT, em)
			p.box(c.x - mid.x * 0.5, c.y - mid.y * 0.5, mid.x, mid.y, _seq_ink(0.0))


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
	while float(j) < c + 1.0: # the next glyph grows in with g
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
