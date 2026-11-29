extends RefCounted

const GOLD := Color("#d9c58b")
const WHITE := Color("#e9e6dd")
const GRAY := Color("#8a8678")
const EDGE := Color("#625744")
const SHADE := Color("#383125")


static func tap_ms(key: String) -> float:
	match key:
		"graham": return GRAHAM_MS
		"conway": return CONWAY_MS
		"bowers": return BOWERS_MS
		"fast_goodstein": return FAST_GOODSTEIN_MS
		"tree": return TREE_MS
		"sscg": return SSCG_MS
		"busy_beaver": return BUSY_BEAVER_MS
		"beeping_beaver": return BEEPING_BEAVER_MS
		"oracle_beaver": return ORACLE_BEAVER_MS
		"rayo": return RAYO_MS
	return 130.0


static func draw(p, key: String, n: int, phase: float, machine: Dictionary) -> void:
	match key:
		"graham": _graham(p, n, phase, machine)
		"conway": _conway(p, n, phase, machine)
		"bowers": _bowers(p, n, phase, machine)
		"fast_goodstein": _fast_goodstein(p, n, phase, machine)
		"tree": _tree(p, n, phase, machine)
		"sscg": _sscg(p, n, phase, machine)
		"busy_beaver": _busy_beaver(p, n, phase, machine)
		"beeping_beaver": _beeping_beaver(p, n, phase, machine)
		"oracle_beaver": _oracle_beaver(p, n, phase, machine)
		"rayo": _rayo(p, n, phase, machine)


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



const SSCG_MS := 170.0


static func _sscg_x(col: int, col_eff: float) -> float:
	if col_eff <= 6.0:
		return 12.0 + float(col) * 8.0
	var split: float = col_eff - 3.0
	if float(col) >= split:
		return 60.0 - (col_eff - float(col)) * 8.0
	return 12.0 + 24.0 * (float(col) / split)


static func _sscg_pos(k: int, col_eff: float) -> Vector2:
	return Vector2(_sscg_x(k >> 1, col_eff), 8.0 if (k & 1) == 0 else 17.0)


static func _sscg_draw_packed(p, col_eff: float, packed_rungs: bool) -> void:
	var split: float = col_eff - 3.0
	var density: float = clampf(log(split / 3.0) / log(500.0), 0.0, 0.78)
	if density > 0.01:
		p.box(12.0, 8.0, 24.0, 9.0, Color(SHADE, SHADE.a * density))
	if not packed_rungs:
		return
	p.stroke(Vector2(12.0, 8.0), Vector2(36.0, 8.0), EDGE)
	p.stroke(Vector2(12.0, 17.0), Vector2(36.0, 17.0), EDGE)
	for j: int in range(12):
		var rx: float = 12.0 + 24.0 * float(j) / 12.0
		p.stroke(Vector2(rx, 8.0), Vector2(rx, 17.0), EDGE)
	p.dot(12.0, 8.0, GRAY, 1.4)
	p.dot(12.0, 17.0, GRAY, 1.4)


static func _sscg(p, n: int, phase: float, _machine: Dictionary) -> void:
	var step: int = maxi(n, 0)
	var t: float = 1.0 if step == 0 else clampf(phase, 0.0, 1.0)
	var col_prev: int = maxi(step - 1, 0) >> 1
	var col_curr: int = step >> 1
	var col_eff: float = lerpf(float(col_prev), float(col_curr), t)
	var e_cool: Color = GOLD.lerp(EDGE, t)
	var d_cool: Color = GOLD.lerp(GRAY, t)

	if col_eff > 6.0 or col_curr > 15:
		_sscg_draw_packed(p, col_eff, col_curr > 15)

	var col_min: int = 0 if col_curr <= 15 else maxi(0, col_prev - 3)
	var k_start: int = col_min * 2
	var split: float = col_eff - 3.0
	var pack_dot_a: float = 1.0 if col_eff <= 6.0 else clampf((24.0 / split - 2.2) / 3.0, 0.0, 1.0)

	for k: int in range(k_start, step):
		var pos_e: Vector2 = _sscg_pos(k, col_eff)
		var fade_e: float = 1.0 if col_curr <= 15 or (k >> 1) >= col_curr - 3 else 1.0 - t
		if fade_e <= 0.01:
			continue
		var c_e: Color = e_cool if k == step - 1 else EDGE
		if (k & 1) == 1:
			p.stroke(_sscg_pos(k - 1, col_eff), pos_e, Color(c_e, c_e.a * fade_e))
		if k >= 2 and (k - 2) >= k_start:
			p.stroke(_sscg_pos(k - 2, col_eff), pos_e, Color(c_e, c_e.a * fade_e))

	var tip: Vector2 = _sscg_pos(step, col_eff)
	if step > 0 and t > 0.001:
		var src: Vector2 = _sscg_pos(step - 1 if (step & 1) == 1 else step - 2, col_eff)
		var end_pt: Vector2 = src.lerp(tip, t)
		p.stroke(src, end_pt, GOLD)
		if (step & 1) == 1 and step >= 3:
			var rail: Vector2 = _sscg_pos(step - 2, col_eff)
			p.stroke(rail, rail.lerp(tip, t), GOLD)
		else:
			tip = end_pt

	for k: int in range(k_start, step):
		var pos_d: Vector2 = _sscg_pos(k, col_eff)
		var col_k: int = k >> 1
		var dot_a: float = 1.0
		if col_eff > 6.0 and col_k > 0 and float(col_k) < split:
			dot_a = pack_dot_a if col_curr <= 15 else 1.0 - t
		if dot_a > 0.01:
			var c_d: Color = d_cool if k == step - 1 else GRAY
			var rad: float = lerpf(1.5, 1.4, t) if k == step - 1 else 1.4
			p.dot(pos_d.x, pos_d.y, Color(c_d, c_d.a * dot_a), rad)
	if step == 0 or t > 0.001:
		var tip_a: float = 1.0 if step == 0 else clampf(t * 1.4, 0.0, 1.0)
		p.dot(tip.x, tip.y, Color(GOLD, GOLD.a * tip_a), 1.5 if step == 0 else lerpf(0.5, 1.5, t))


const BUSY_BEAVER_MS := 170.0


static func _busy_beaver(p, n: int, phase: float, machine: Dictionary) -> void:
	var raw_t: float = 1.0 if n == 0 else clampf(phase, 0.0, 1.0)
	if n <= 107:
		_busy_beaver_tape(p, n, raw_t, machine)
	else:
		_busy_beaver_budget(p, n - 103, raw_t)


static func _busy_beaver_tape(p, n: int, raw_t: float, machine: Dictionary) -> void:
	var tape_val: Variant = machine.get("tape")
	var tape: Dictionary = tape_val if tape_val is Dictionary else {}
	var head: int = int(machine.get("head", 0))
	var prior_head: int = int(machine.get("prior_head", head))
	var prior_state: int = int(machine.get("prior_state", 0))
	var state: int = int(machine.get("state", 0))
	var prior_val: int = int(machine.get("prior_value", 0))
	var write_t: float = 1.0 if n == 0 else clampf(raw_t * 2.2, 0.0, 1.0)
	var move_u: float = 1.0 if n == 0 else clampf((raw_t - 0.18) / 0.82, 0.0, 1.0)
	var move_t: float = move_u * move_u * (3.0 - 2.0 * move_u)
	var pulse: float = 0.0 if n == 0 else sin(raw_t * PI)
	var cam: float = lerpf(float(prior_head - clampi(prior_head, -7, 7)), float(head - clampi(head, -7, 7)), move_t)
	p.stroke(Vector2(6.0, 12.8), Vector2(66.0, 12.8), SHADE)
	var base_addr: int = int(floorf(cam))
	for offset in range(-8, 10):
		var addr: int = base_addr + offset
		var cx: float = 36.0 + (float(addr) - cam) * 3.6
		var fade: float = clampf((30.6 - absf(cx - 36.0)) / 3.6, 0.0, 1.0)
		if fade <= 0.0:
			continue
		p.box(cx - 0.28, 12.8, 0.56, 0.85, Color(EDGE, fade * 0.75))
		var val: int = int(tape.get(addr, 0))
		var h: float = 3.2 if val != 0 else 0.0
		var ink: Color = Color(GRAY, fade)
		if n > 0 and addr == prior_head:
			h = lerpf(3.2 if prior_val != 0 else 0.0, h, write_t)
			ink = Color(GRAY.lerp(GOLD, pulse), fade)
		if h > 0.08:
			p.box(cx - 1.1, 12.2 - h, 2.2, h, ink)
	var head_x: float = 36.0 + (lerpf(float(prior_head), float(head), move_t) - cam) * 3.6
	var stem_ink: Color = GOLD.lerp(WHITE, move_t) if state < 0 else GOLD
	p.box(head_x - 1.5, 4.4, 3.0, 1.4, WHITE)
	p.stroke(Vector2(head_x, 5.8), Vector2(head_x, 7.6), stem_ink)
	for i in range(4):
		p.dot(27.0 + float(i) * 5.0, 18.4, EDGE, 0.85)
	p.box(48.5, 16.9, 1.0, 3.0, SHADE.lerp(WHITE, move_t) if state < 0 else SHADE)
	var from_sx: float = 49.0 if prior_state < 0 else 27.0 + float(prior_state) * 5.0
	var to_sx: float = 49.0 if state < 0 else 27.0 + float(state) * 5.0
	p.dot(lerpf(from_sx, to_sx, move_t), 18.4, stem_ink, 1.35)


static func _busy_beaver_carry_place(hi: int) -> int:
	var place: int = 0
	var rem: int = hi
	while rem > 0 and rem % 10 == 0:
		rem = int(float(rem) / 10.0)
		place += 1
	return place


static func _busy_beaver_budget(p, k: int, raw_t: float) -> void:
	var t: float = raw_t * raw_t * (3.0 - 2.0 * raw_t)
	var pulse: float = sin(raw_t * PI)
	p.stroke(Vector2(6.0, 12.8), Vector2(66.0, 12.8), SHADE)
	for offset in range(-8, 9):
		var cx: float = 36.0 + float(offset) * 3.6
		var fade: float = clampf((30.6 - absf(cx - 36.0)) / 3.6, 0.0, 1.0)
		if fade > 0.0:
			p.box(cx - 0.28, 12.8, 0.56, 0.85, Color(EDGE, fade * 0.55))
	p.box(34.5, 4.4, 3.0, 1.4, WHITE)
	p.stroke(Vector2(36.0, 5.8), Vector2(36.0, 7.6), EDGE.lerp(GOLD, pulse))
	var prev_k: int = k - 1
	var prev_hi: int = int(float(prev_k) / 10.0)
	var hi: int = int(float(k) / 10.0)
	var prev_ones: int = prev_k % 10
	var ones: int = k % 10
	var prev_carry: int = _busy_beaver_carry_place(prev_hi)
	var cur_carry: int = _busy_beaver_carry_place(hi)
	var p_rem: int = prev_hi
	var c_rem: int = hi
	var place: int = 0
	while p_rem > 0 or c_rem > 0:
		var pd: int = p_rem % 10
		var cd: int = c_rem % 10
		var bh: float = lerpf(float(pd), float(cd), t) * 0.45
		if bh > 0.08:
			var was_g: bool = prev_ones == 0 and place == prev_carry
			var is_g: bool = ones == 0 and place == cur_carry
			var b_ink: Color = GOLD if (was_g and is_g) else (GOLD.lerp(GRAY, t) if was_g else (GRAY.lerp(GOLD, t) if is_g else GRAY))
			p.box(22.6 - float(place) * 2.8, 20.0 - bh, 1.6, bh, b_ink)
		p_rem = int(float(p_rem) / 10.0)
		c_rem = int(float(c_rem) / 10.0)
		place += 1
	var dot_count: int = maxi(prev_ones, ones)
	for i in range(dot_count):
		var dx: float = 29.0 + float(i) * 3.2
		var a: float = (1.0 - t) if ones == 0 else (t if i == ones - 1 else 1.0)
		if a <= 0.02:
			continue
		var is_new: bool = ones > 0 and i == ones - 1
		var is_prev: bool = prev_ones > 0 and i == prev_ones - 1
		var d_ink: Color = GOLD if is_new else (GOLD.lerp(GRAY, t) if (is_prev and ones > 0) else (GOLD if (is_prev and ones == 0) else GRAY))
		var rad: float = lerpf(0.35, 1.25, t) if is_new else (lerpf(1.25, 1.0, t) if (is_prev and ones > 0) else (1.25 if (is_prev and ones == 0) else 1.0))
		p.dot(dx, 18.4, Color(d_ink, a), rad)
	for dash in range(3):
		p.box(60.0, 16.0 + float(dash) * 1.9, 0.9, 1.0, EDGE)


const BEEPING_BEAVER_MS := 220.0


static func _beeping_beaver_smooth(edge0: float, edge1: float, x: float) -> float:
	var u: float = clampf((x - edge0) / (edge1 - edge0), 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


static func _beeping_beaver_beep_x(s: int) -> float:
	return 14.0 + 38.0 * (1.0 - 1.0 / (1.0 + 0.09 * float(maxi(s - 1, 0))))


static func _beeping_beaver_width(s: int) -> float:
	var w: float = 5.6 if s >= 10000 else 0.0
	var d3: int = int(float(s) / 1000.0) % 10
	var d2: int = int(float(s) / 100.0) % 10
	var d1: int = int(float(s) / 10.0) % 10
	var d0: int = s % 10
	if d3 > 0:
		w += float(d3) * 2.9 + 2.0
	if d2 > 0:
		w += float(d2) * 2.3 + 2.0
	if d1 > 0:
		w += float(d1) * 2.0 + 2.0
	if d0 > 0:
		w += float(d0) * 2.2
	return maxf(w, 1.0)


static func _beeping_beaver_tier(p, x: float, count: int, w: float, h: float, pitch: float, sx: float, base_ink: Color, hi_ink: Color, is_tail: bool, add_gap: bool) -> float:
	if count <= 0:
		return x
	for i in range(count):
		p.box(x + float(i) * pitch * sx, 20.5 - h, w * sx, h, hi_ink if (is_tail and i == count - 1) else base_ink)
	return x + float(count) * pitch * sx + (2.0 * sx if add_gap else 0.0)


static func _beeping_beaver_budget(p, s: int, sx: float, last_ink: Color, alpha: float) -> float:
	if alpha <= 0.001:
		return 10.0
	var d4: int = 1 if s >= 10000 else 0
	var d3: int = int(float(s) / 1000.0) % 10
	var d2: int = int(float(s) / 100.0) % 10
	var d1: int = int(float(s) / 10.0) % 10
	var d0: int = s % 10
	var x: float = 10.0
	var base_ink: Color = Color(GRAY, alpha)
	var hi_ink: Color = Color(last_ink, alpha)
	if d4 > 0:
		p.box(x, 14.1, 3.6 * sx, 6.4, Color(EDGE, alpha) if (d3 + d2 + d1 + d0 > 0) else hi_ink)
		x += 5.6 * sx
	x = _beeping_beaver_tier(p, x, d3, 2.2, 6.0, 2.9, sx, base_ink, hi_ink, d2 + d1 + d0 == 0, true)
	x = _beeping_beaver_tier(p, x, d2, 1.7, 4.6, 2.3, sx, base_ink, hi_ink, d1 + d0 == 0, true)
	x = _beeping_beaver_tier(p, x, d1, 1.3, 3.2, 2.0, sx, base_ink, hi_ink, d0 == 0, true)
	return _beeping_beaver_tier(p, x, d0, 1.3, 1.4, 2.2, sx, base_ink, hi_ink, true, false)


static func _beeping_beaver(p, n: int, phase: float, _machine: Dictionary) -> void:
	var k: int = maxi(n, 0)
	var t: float = clampf(phase, 0.0, 1.0)
	var move: float = _beeping_beaver_smooth(0.0, 0.55, t)
	var cool: float = _beeping_beaver_smooth(0.0, 0.45, t)

	# Open non-halting timeline ray fading into endless silence on the right.
	p.stroke(Vector2(10.0, 8.0), Vector2(56.0, 8.0), EDGE)
	p.dot(58.5, 8.0, EDGE, 0.45)
	p.dot(61.0, 8.0, SHADE, 0.4)
	p.dot(63.5, 8.0, Color(SHADE, 0.55), 0.35)

	if k == 0:
		p.box(14.0 - 0.8, 8.0 - 2.6, 1.6, 5.2, GOLD)
		_beeping_beaver_budget(p, 1, 1.0, GOLD, 1.0)
		return

	var bx: float = lerpf(_beeping_beaver_beep_x(k), _beeping_beaver_beep_x(k + 1), move)
	var ring: float = clampf((t - 0.30) / 0.70, 0.0, 1.0)
	var pulse: float = sin(PI * ring)
	var bw: float = 1.6 + 0.35 * pulse
	var bh: float = 5.2 + 2.2 * pulse
	p.box(bx - bw * 0.5, 8.0 - bh * 0.5, bw, bh, GOLD.lerp(WHITE, 0.75 * pulse))
	if ring > 0.001 and ring < 0.999:
		var spread: float = lerpf(1.8, 6.0, ring)
		var half_h: float = lerpf(2.6, 0.6, ring)
		var wave_ink: Color = Color(GOLD, (1.0 - ring) * 0.85)
		p.stroke(Vector2(bx - spread, 8.0 - half_h), Vector2(bx - spread, 8.0 + half_h), wave_ink)
		p.stroke(Vector2(bx + spread, 8.0 - half_h), Vector2(bx + spread, 8.0 + half_h), wave_ink)

	var sx_prev: float = minf(1.0, 52.0 / _beeping_beaver_width(k))
	var sx_curr: float = minf(1.0, 52.0 / _beeping_beaver_width(k + 1))
	if (k + 1) % 10 != 0:
		var sx: float = lerpf(sx_prev, sx_curr, move)
		var next_x: float = _beeping_beaver_budget(p, k, sx, GOLD.lerp(GRAY, cool), 1.0)
		if move > 0.001:
			var h_in: float = 1.4 * move
			p.box(next_x, lerpf(22.5, 20.5 - h_in, move), 1.3 * sx, h_in, WHITE.lerp(GOLD, move))
	else:
		_beeping_beaver_budget(p, k, sx_prev, GOLD.lerp(GRAY, cool), 1.0 - _beeping_beaver_smooth(0.0, 0.55, t))
		_beeping_beaver_budget(p, k + 1, sx_curr, WHITE.lerp(GOLD, move), _beeping_beaver_smooth(0.25, 0.85, t))


const ORACLE_BEAVER_MS := 240.0
const ORACLE_BEAVER_VISIBLE := 8

static func _oracle_beaver_slot(index: int, count: int) -> float:
	return 36.0 - float(count - 1) * 2.75 + float(index) * 5.5

static func _oracle_beaver_col_fill(hidden: int, decade: int) -> float:
	var lo := 0.0 if decade == 0 else pow(10.0, float(decade))
	var hi := pow(10.0, float(decade + 1))
	return clampf((float(hidden) - lo) / (hi - lo), 0.0, 1.0)

static func _oracle_beaver(p, n: int, phase: float, _machine: Dictionary) -> void:
	if n > 0 and phase <= 0.0:
		_oracle_beaver(p, n - 1, 1.0, _machine)
		return
	p.stroke(Vector2(14.0, 5.5), Vector2(58.0, 5.5), EDGE)
	if n <= 0:
		p.stroke(Vector2(36.0, 5.5), Vector2(36.0, 16.0), EDGE)
		p.dot(36.0, 5.5, GOLD, 0.75)
		p.dot(36.0, 17.5, GOLD, 1.55)
		return
	var t := clampf(phase, 0.0, 1.0)
	var move := clampf(t / 0.72, 0.0, 1.0)
	var scrolling := n >= ORACLE_BEAVER_VISIBLE
	var prev_vis := ORACLE_BEAVER_VISIBLE if scrolling else n
	var next_vis := ORACLE_BEAVER_VISIBLE if scrolling else n + 1
	var old_x := _oracle_beaver_slot(prev_vis - 1, prev_vis)
	var new_x := _oracle_beaver_slot(next_vis - 1, next_vis)
	var spine_l := 16.75 if scrolling else lerpf(_oracle_beaver_slot(0, n), _oracle_beaver_slot(0, n + 1), move)
	var spine_r := new_x if scrolling else lerpf(old_x, new_x, move)
	if spine_r - spine_l > 0.1:
		p.stroke(Vector2(spine_l, 17.5), Vector2(spine_r, 17.5), SHADE)
	if scrolling:
		var h0 := n - ORACLE_BEAVER_VISIBLE
		var absorb := sin(PI * clampf((t - 0.15) / 0.55, 0.0, 1.0))
		for d: int in range(6):
			var f0 := _oracle_beaver_col_fill(h0, d)
			var f1 := _oracle_beaver_col_fill(h0 + 1, d)
			var h := lerpf(f0, f1, move) * 8.0
			if h > 0.08:
				var ink := EDGE.lerp(GRAY, absorb * 0.65) if f1 > f0 else EDGE
				p.box(12.6 - float(d) * 1.9, 18.8 - h, 1.35, h, ink)
	for i: int in range(prev_vis):
		if scrolling and i == 0:
			if 1.0 - move > 0.02:
				p.dot(lerpf(16.75, 13.3, move), 17.5, Color(GRAY, 1.0 - move), lerpf(1.35, 0.5, move))
		else:
			var x := lerpf(_oracle_beaver_slot(i, prev_vis), _oracle_beaver_slot(i - 1 if scrolling else i, next_vis), move)
			var is_prev := i == prev_vis - 1
			p.dot(x, 17.5, GOLD.lerp(GRAY, move) if is_prev else GRAY, lerpf(1.55, 1.35, move) if is_prev else 1.35)
	var old_tap := 1.0 - clampf(t / 0.50, 0.0, 1.0)
	if old_tap > 0.01:
		var tap_x := lerpf(old_x, _oracle_beaver_slot(prev_vis - 2 if scrolling else prev_vis - 1, next_vis), move)
		p.stroke(Vector2(tap_x, 5.5), Vector2(tap_x, 16.0), Color(EDGE, old_tap))
		p.dot(tap_x, 5.5, Color(GOLD, old_tap), 0.75)
	var rise := clampf((t - 0.30) / 0.62, 0.0, 1.0)
	if rise > 0.01:
		var tip_y := lerpf(16.0, 5.5, rise)
		var glow := sin(PI * clampf((t - 0.30) / 0.70, 0.0, 1.0))
		p.stroke(Vector2(new_x, 16.0), Vector2(new_x, tip_y), EDGE.lerp(GOLD, glow))
	var contact := clampf((t - 0.85) / 0.15, 0.0, 1.0)
	if contact > 0.01:
		p.dot(new_x, 5.5, Color(GOLD, contact), 0.75 * contact)
	if move > 0.01:
		p.dot(lerpf(new_x + 4.5, new_x, move), 17.5, Color(GOLD, clampf(move * 1.4, 0.0, 1.0)), lerpf(0.6, 1.55, move))


const RAYO_MS := 180.0
const RAYO_LEFT := 8.0
const RAYO_BAR_Y := 8.5
const RAYO_BAR_H := 8.0
const RAYO_BAR_W := 2.0
const RAYO_PITCH := 3.8
const RAYO_WINDOW := 8

static func _rayo_prefix_w(packed: int) -> float:
	if packed <= 0:
		return 0.0
	var u: float = log(float(packed)) / log(10.0)
	var span: float = u if u <= 6.0 else 6.0 + (u - 6.0) / (1.0 + (u - 6.0))
	return RAYO_BAR_W + 4.0 * span

static func _rayo(p, n: int, phase: float, _machine: Dictionary) -> void:
	if n <= 0:
		return
	var t: float = clampf(phase, 0.0, 1.0)
	var packed_prev: int = maxi(n - 1 - RAYO_WINDOW, 0)
	var packed_next: int = maxi(n - RAYO_WINDOW, 0)
	var rise_h: float = RAYO_BAR_H * t
	if packed_prev > 0:
		var old_pref: float = _rayo_prefix_w(packed_prev)
		var new_pref: float = _rayo_prefix_w(packed_next)
		var gap: float = RAYO_PITCH - RAYO_BAR_W
		var old_start: float = RAYO_LEFT + old_pref + gap
		var new_start: float = RAYO_LEFT + new_pref + gap
		p.box(RAYO_LEFT, RAYO_BAR_Y, lerpf(old_pref, new_pref, t), RAYO_BAR_H, EDGE)
		p.box(lerpf(old_start, RAYO_LEFT + new_pref - RAYO_BAR_W, t), RAYO_BAR_Y, RAYO_BAR_W, RAYO_BAR_H, GRAY.lerp(EDGE, t))
		for i in range(1, RAYO_WINDOW):
			var bar_x: float = lerpf(old_start + float(i) * RAYO_PITCH, new_start + float(i - 1) * RAYO_PITCH, t)
			var ink: Color = GOLD.lerp(GRAY, t) if i == RAYO_WINDOW - 1 else GRAY
			p.box(bar_x, RAYO_BAR_Y, RAYO_BAR_W, RAYO_BAR_H, ink)
		if rise_h > 0.01:
			var rise_x: float = lerpf(old_start + float(RAYO_WINDOW) * RAYO_PITCH, new_start + float(RAYO_WINDOW - 1) * RAYO_PITCH, t)
			p.box(rise_x, RAYO_BAR_Y + RAYO_BAR_H - rise_h, RAYO_BAR_W, rise_h, GOLD)
	else:
		var prev_bars: int = n - 1
		for i in range(prev_bars):
			var ink: Color = GRAY.lerp(EDGE, t) if packed_next > 0 and i == 0 else (GOLD.lerp(GRAY, t) if i == prev_bars - 1 else GRAY)
			p.box(RAYO_LEFT + float(i) * RAYO_PITCH, RAYO_BAR_Y, RAYO_BAR_W, RAYO_BAR_H, ink)
		if rise_h > 0.01:
			p.box(RAYO_LEFT + float(prev_bars) * RAYO_PITCH, RAYO_BAR_Y + RAYO_BAR_H - rise_h, RAYO_BAR_W, rise_h, GOLD)
