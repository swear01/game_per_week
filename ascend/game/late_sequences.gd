extends RefCounted

const GOLD := Color("#d9c58b")
const WHITE := Color("#e9e6dd")
const GRAY := Color("#8a8678")
const EDGE := Color("#625744")
const SHADE := Color("#383125")
const TREE_ALT := Color("#8fb0b8") # TREE's second node colour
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


# Layer k gets finer: chevron pitch shrinks x0.85 per layer down to a floor,
# so the band reads as a denser texture; past the floor the aperture and the
# sideways offset keep changing per layer (golden-ratio steps), never repeating.
static func _gsc(k: int) -> float:
	return maxf(0.4, pow(0.85, float(k)))


static func _gfr(k: int) -> float:
	return fposmod(float(k) * 0.618034, 1.0)


# Chevrons per row and rows of layer k (view width w).
static func _graham_shape(k: int, w: float) -> Vector2i:
	var per_row: int = maxi(1, int(w * 0.94 / (GRAHAM_PITCH * _gsc(k))))
	var m: int = 3 * int(pow(3.0, float(mini(k, 7))))
	var rows: int = mini(ceili(float(m) / float(per_row)), GRAHAM_ROWS if k <= GRAHAM_FLOOR_K else 2 + int(_gfr(k) * 3.0))
	return Vector2i(mini(m, per_row), maxi(1, mini(rows, GRAHAM_BAND_MAX / per_row)))


static func _graham_h(k: int, w: float) -> float:
	return (float(_graham_shape(k, w).y) * GRAHAM_ROW + 1.8) * _gsc(k)


static func _graham_x(k: int, j: int, cx: float, w: float) -> Vector2:
	var s: Vector2i = _graham_shape(k, w)
	var m: int = mini(3 * int(pow(3.0, float(mini(k, 7)))), s.x * s.y)
	var row: int = j / s.x
	var cnt: int = mini(s.x, m - row * s.x)
	var sc: float = _gsc(k)
	var off: float = (_gfr(k) - 0.5) * GRAHAM_PITCH * sc if k > GRAHAM_FLOOR_K else 0.0
	return Vector2(cx + off + (float(j % s.x) - float(cnt - 1) * 0.5) * GRAHAM_PITCH * sc, float(row) * GRAHAM_ROW * sc)


# A tap has two beats. 0..0.38: the top band squeezes into a gold core on the
# centre axis. 0.38..1: the core bursts up into the new band while the stack
# sinks and dims. Every 16th layer a gold shimmer crosses the new band.
const GRAHAM_SQUEEZE := 0.38


static func _graham(p, n: int, phase: float, _machine: Dictionary) -> void:
	var e: float = 1.0 if n <= 0 else clampf(phase, 0.0, 1.0)
	var b1: float = smoothstep(0.0, 1.0, e / GRAHAM_SQUEEZE)
	var b2: float = clampf((e - GRAHAM_SQUEEZE) / (1.0 - GRAHAM_SQUEEZE), 0.0, 1.0)
	var burst: float = 1.0 - pow(1.0 - b2, 3.0)
	var squeeze: float = b1 * (1.0 - burst) if n > 0 else 0.0
	var v: Rect2 = _view(p)
	var cx: float = v.get_center().x
	var w: float = v.size.x
	var y0: float = v.position.y + 3.0 - _graham_h(n, w) * (1.0 - burst)
	var core: Vector2 = Vector2(cx, y0 + _graham_h(n, w) + _graham_h(n - 1, w) * 0.4) if n > 0 else Vector2.ZERO
	var y: float = y0
	for k: int in range(n, -1, -1):
		if y > v.end.y:
			break
		var s: Vector2i = _graham_shape(k, w)
		var m: int = mini(3 * int(pow(3.0, float(mini(k, 7)))), s.x * s.y)
		var fresh: bool = k == n and n > 0
		var age: float = 0.0 if k == n else float(n - k) - (1.0 - burst)
		var ink: Color = _seq_ink(age, minf(1.0, b2 * 3.0) if fresh else 1.0)
		var pinch: float = squeeze if k == n - 1 else 0.0
		if pinch > 0.0:
			ink = Color(ink.lerp(GOLD, pinch), ink.a)
		var sc: float = _gsc(k)
		var ap: float = 0.95 * (0.7 + 0.6 * _gfr(k + 3))
		for j: int in range(m if (not fresh or b2 > 0.0) else 0):
			var at: Vector2 = _graham_x(k, j, cx, w)
			var x: float = lerpf(at.x, cx, 0.92 * pinch)
			var top: float = y + at.y
			var sz: float = sc
			if fresh:
				x = lerpf(core.x, at.x, burst)
				top = lerpf(core.y, top, burst)
				sz = lerpf(_gsc(k - 1), sc, burst)
			if top > v.end.y or top < v.position.y - GRAHAM_ROW:
				continue
			p.stroke(Vector2(x - ap * sz, top + 1.8 * sz), Vector2(x, top), ink)
			p.stroke(Vector2(x, top), Vector2(x + ap * sz, top + 1.8 * sz), ink)
		y += _graham_h(k - 1, w) if k > 0 else 0.0
	if n <= 0:
		return
	var glow: float = b1 if e < GRAHAM_SQUEEZE else pow(1.0 - b2, 2.0)
	if glow > 0.0:
		p.dot(core.x, core.y, Color(GOLD, 0.3 * glow), 0.6 + 1.8 * glow)
		p.dot(core.x, core.y, Color(GOLD.lerp(WHITE, glow), glow), 0.3 + 0.8 * glow)
	if n % 16 == 0 and b2 > 0.0:
		var st: float = clampf(float(n) / 64.0, 0.25, 1.0)
		var sh: float = sin(PI * b2)
		var ly: float = p.origin.y + (y0 + _graham_h(n, w) * 0.5) * p.unit
		var lx: float = lerpf(p.bounds.position.x, p.bounds.end.x, b2)
		p.line(Vector2(p.bounds.position.x, ly), Vector2(p.bounds.end.x, ly), Color(GOLD, 0.55 * st * sh), p.unit * (0.25 + 0.35 * st))
		p.line(Vector2(lx - p.unit * 14.0 * st, ly), Vector2(lx, ly), Color(WHITE, st * sh), p.unit * (0.35 + 0.45 * st))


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


# Two beats: 0..0.45 the carry flashes white and every branch blooms outward
# with golden echo forks; 0.45..1 the echoes fade into the settled next tree.
const FG_BLOOM := 0.45


static func _fast_goodstein(p, n: int, phase: float, _machine: Dictionary) -> void:
	var e: float = 1.0 if n <= 0 else clampf(phase, 0.0, 1.0)
	var b1: float = clampf(e / FG_BLOOM, 0.0, 1.0)
	var b2: float = clampf((e - FG_BLOOM) / (1.0 - FG_BLOOM), 0.0, 1.0)
	var mv: float = smoothstep(0.0, 1.0, b1)
	var echo: float = (b1 if e < FG_BLOOM else 1.0 - b2) if n > 0 else 0.0
	var old_t: Dictionary = _fg_screen(maxi(n, 0))
	var new_t: Dictionary = _fg_screen(maxi(n, 0) + 1)
	var keys: Array = new_t.keys()
	for k in old_t.keys():
		if not new_t.has(k):
			keys.append(k)
	var pos: Dictionary = {}
	var ink: Dictionary = {}
	for k in keys:
		pos[k] = _fg_anchor(old_t, k).lerp(_fg_anchor(new_t, k), mv)
		if not old_t.has(k):
			ink[k] = Color(WHITE.lerp(GOLD, b2), mv)
		elif not new_t.has(k):
			ink[k] = Color(GRAY, 1.0 - mv)
		else:
			ink[k] = GRAY
	var root: Vector2 = pos["r"]
	for k in keys:
		pos[k] = root + (pos[k] - root) * (1.0 + 0.1 * echo)
	for k in keys:
		var par: String = (new_t[k][1] if new_t.has(k) else old_t[k][1])
		if par == "":
			continue
		p.stroke(pos[par], pos[k], Color(ink[k], 0.7 * ink[k].a))
		if echo > 0.0:
			var d: Vector2 = (pos[k] - pos[par]) * (0.6 + 0.5 * echo)
			for sg: float in [-1.0, 1.0]:
				p.stroke(pos[par], pos[par] + d.rotated(sg * 0.42 * echo), Color(GOLD, 0.45 * echo * ink[k].a))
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


const TREE_M := 500
const TREE_GROWTH := 5.0 # glyph count multiplier per tap
const GRAHAM_FLOOR_K := 5 # past this layer only aperture/offset/rows vary
const GRAHAM_BAND_MAX := 120 # chevrons drawn per band


static func _tree_count(n: int) -> float:
	return 1.0 if n <= 0 else 3.0 * pow(TREE_GROWTH, float(mini(n, 400) - 1))


static func _tree_at(i: int, m: int, scale: float, th_off: float = 0.0) -> Vector2:
	var rho: float = sqrt(float(i - 1) / float(m)) * scale
	var th: float = float(i) * 2.399963 + th_off
	return Vector2(36.0 + TREE_AX * rho * cos(th), 12.5 + TREE_AY * rho * sin(th))


# State n draws min(count, TREE_M) glyphs on the spiral. A tap shrinks the old
# spiral into the core (every few old glyphs survive, the rest fade, the
# survivors swirl to their new slots) and a fresh outer ring grows in.
static func _tree(p, n: int, phase: float, _machine: Dictionary) -> void:
	var c_cur: float = _tree_count(n)
	var c_prev: float = _tree_count(n - 1) if n > 0 else 1.0
	var e: float = 1.0 if n <= 0 else clampf(phase, 0.0, 1.0)
	var mn: int = int(minf(c_cur, float(TREE_M)))
	var mp: int = int(minf(c_prev, float(TREE_M)))
	if n <= 0:
		mp = mn
	var r: float = (c_prev / c_cur if n <= 400 else 1.0 / TREE_GROWTH) if n > 0 else 1.0
	var a: float = minf(1.0, float(mn) * r / float(mp))
	var gap: float = sqrt(PI * TREE_AX * TREE_AY / lerpf(float(mp), float(mn), e))
	var last: int = 0
	for i: int in range(1, mp + 1):
		var idx: int = int(float(i) * a)
		var keep: bool = n <= 0 or idx != int(float(i - 1) * a)
		var age: float = 1.0 + 1.6 * (1.0 - float(i) / float(mp))
		var jid: int = i
		var at: Vector2
		var al: float = 1.0
		if keep:
			if n > 0:
				idx = maxi(idx, 1)
				last = idx
			else:
				idx = i
			var rt0: Vector2 = Vector2(sqrt(float(i - 1) / float(mp)), float(i) * 2.399963)
			var rt1: Vector2 = Vector2(sqrt(float(idx - 1) / float(mn)), float(idx) * 2.399963)
			var rr: float = lerpf(rt0.x, rt1.x, e)
			var th: float = lerp_angle(rt0.y, rt1.y, e)
			at = Vector2(36.0 + TREE_AX * rr * cos(th), 12.5 + TREE_AY * rr * sin(th))
			age = lerpf(age, 1.0 + 1.6 * (1.0 - float(idx) / float(mn)), e)
			if e >= 0.5:
				jid = idx
		else:
			at = _tree_at(i, mp, lerpf(1.0, sqrt(r), e))
			al = 1.0 - e
		if al > 0.02:
			_tree_glyph(p, jid, at, gap, 1.0, _seq_ink(age, al))
	if n <= 0:
		return
	for i: int in range(last + 1, mn + 1):
		var f: float = float(i - last) / float(maxi(1, mn - last))
		var g: float = clampf((e - 0.7 * f) / 0.3, 0.0, 1.0)
		if g > 0.0:
			_tree_glyph(p, i, _tree_at(i, mn, 1.0), gap, g, _seq_ink((1.0 + 1.6 * (1.0 - float(i) / float(mn))) * e))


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
	var alt := Color(ink.lerp(TREE_ALT, 0.65), ink.a)
	for i: int in pts.size():
		var q: Vector2 = pts[i]
		p.dot(q.x, q.y, alt if (h >> (11 + i)) & 1 else ink, maxf(0.3, s * 0.28))
