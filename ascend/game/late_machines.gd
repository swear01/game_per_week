extends RefCounted
# Stages 34-38: SSCG, busy beaver, beeping beaver, oracle beaver, Rayo.

const GOLD := Color("#d9c58b")
const WHITE := Color("#e9e6dd")
const GRAY := Color("#8a8678")
const EDGE := Color("#625744")
const SHADE := Color("#383125")
const BB4 := ["1RB", "1LB", "1LA", "0LC", "1RZ", "1LD", "1RD", "0RA"]
const CX := 36.0
const CY := 12.5

static var _cache: Dictionary = {}


static func tap_ms(key: String) -> float:
	match key:
		"sscg": return 220.0
		"busy_beaver": return 200.0
		"beeping_beaver": return 260.0
		"oracle_beaver": return 300.0
		"rayo": return 200.0
	return 200.0


static func draw(p, key: String, n: int, phase: float, _machine: Dictionary) -> void:
	var m: int = maxi(n, 0)
	var e: float = 1.0 if m == 0 else clampf(phase, 0.0, 1.0)
	match key:
		"sscg": _sscg(p, m, e)
		"busy_beaver": _busy(p, m, e)
		"beeping_beaver": _beeping(p, m, e)
		"oracle_beaver": _oracle(p, m, e)
		"rayo": _rayo(p, m, e)


static func _h(a: int, b: int, c: int) -> float:
	var x: int = absi((a * 73856093) ^ (b * 19349663) ^ (c * 83492791))
	x = (x ^ (x >> 13)) * 1274126177
	x = x ^ (x >> 16)
	return float(x & 0xffff) / 65535.0


# Newest gold, fading toward floor_ink as the material ages (a in taps).
static func _age(a: float, floor_ink: Color) -> Color:
	return GOLD.lerp(floor_ink, clampf(a / 3.0, 0.0, 1.0))


# ---------- 34 SSCG: a subcubic network grows one vertex per tap ----------

const SSCG_CAP := 1500


static func _sscg_net() -> Dictionary:
	if _cache.has("sscg"):
		return _cache["sscg"]
	var placed: Dictionary = {}
	var pos: Array[Vector2] = []
	var nb: Array = []
	var rx: PackedFloat32Array = PackedFloat32Array()
	var ry: PackedFloat32Array = PackedFloat32Array()
	var front: Array[Vector2i] = [Vector2i(0, 0)]
	var queued: Dictionary = {Vector2i(0, 0): true}
	while pos.size() < SSCG_CAP:
		var best: int = 0
		var best_c: float = INF
		for f in range(front.size()):
			var q: Vector2 = Vector2(front[f].x * 3.4, front[f].y * 3.6)
			var cost: float = (q.x / 2.4) * (q.x / 2.4) + q.y * q.y
			if cost < best_c:
				best_c = cost
				best = f
		var cell: Vector2i = front[best]
		front.remove_at(best)
		var vert: int = 1 if posmod(cell.x + cell.y, 2) == 0 else -1
		var around: Array[Vector2i] = [cell + Vector2i(1, 0), cell + Vector2i(-1, 0), cell + Vector2i(0, vert)]
		var earlier: Array[int] = []
		for o in around:
			if placed.has(o):
				earlier.append(placed[o])
			elif not queued.has(o):
				queued[o] = true
				front.append(o)
		var k: int = pos.size()
		placed[cell] = k
		var at: Vector2 = Vector2(cell.x * 3.4, cell.y * 3.6)
		pos.append(at)
		nb.append(earlier)
		rx.append(maxf(absf(at.x), rx[k - 1] if k > 0 else 0.0))
		ry.append(maxf(absf(at.y), ry[k - 1] if k > 0 else 0.0))
	var net: Dictionary = {"pos": pos, "nb": nb, "rx": rx, "ry": ry}
	_cache["sscg"] = net
	return net


static func _sscg_scale(net: Dictionary, k: int) -> float:
	var rx: PackedFloat32Array = net["rx"]
	var ry: PackedFloat32Array = net["ry"]
	return minf(1.0, minf(31.0 / (rx[k] + 1.5), 10.8 / (ry[k] + 1.5)))


static func _sscg(p, n: int, e: float) -> void:
	var net: Dictionary = _sscg_net()
	var pos: Array = net["pos"]
	var nb: Array = net["nb"]
	var m: int = mini(n, SSCG_CAP - 1)
	var s: float = _sscg_scale(net, m)
	if m > 0:
		s = lerpf(_sscg_scale(net, m - 1), s, e)
	var c: Vector2 = Vector2(CX, CY)
	for k in range(m + 1):
		var a: float = maxf(float(m - k) - 0.5 + e, 0.0)
		var grow: float = e if k == m and m > 0 else 1.0
		if grow < 0.02:
			continue
		var pk: Vector2 = c + (pos[k] as Vector2) * s
		for q: int in nb[k]:
			var pq: Vector2 = c + (pos[q] as Vector2) * s
			p.stroke(pq, pq.lerp(pk, grow), _age(a, EDGE))
	for k in range(m + 1):
		var a: float = maxf(float(m - k) - 0.5 + e, 0.0)
		var pop: float = e if k == m and m > 0 else 1.0
		p.dot(c.x + (pos[k] as Vector2).x * s, c.y + (pos[k] as Vector2).y * s, _age(a, GRAY), 1.25 * maxf(s, 0.35) * pop)



static func _bb_hist() -> Dictionary:
	if _cache.has("bb"):
		return _cache["bb"]
	var tape: Dictionary = {}
	var head: int = 0
	var state: int = 0
	var snaps: Array = [{}]
	var heads: Array[int] = [0]
	for i in range(107):
		var ins: String = BB4[state * 2 + int(tape.get(head, 0))]
		tape[head] = int(ins[0])
		head += 1 if ins[1] == "R" else -1
		state = "ABCD".find(ins[2])
		snaps.append(tape.duplicate())
		heads.append(head)
		if state < 0:
			break
	var lo: int = 0
	var hi: int = 0
	for h in heads:
		lo = mini(lo, h)
		hi = maxi(hi, h)
	var rows: int = hi - lo + 1
	var vals: Array = []
	var vlo: Array[int] = []
	var vhi: Array[int] = []
	var a: int = heads[0] - lo
	var b: int = a
	for c in range(snaps.size()):
		a = mini(a, heads[c] - lo)
		b = maxi(b, heads[c] - lo)
		vlo.append(a)
		vhi.append(b)
		var col: PackedByteArray = PackedByteArray()
		col.resize(rows)
		for r in range(rows):
			col[r] = int((snaps[c] as Dictionary).get(r + lo, 0))
		vals.append(col)
	var out: Dictionary = {"vals": vals, "heads": heads, "lo": lo, "rows": rows, "vlo": vlo, "vhi": vhi}
	_cache["bb"] = out
	return out



# ---------- 35 busy beaver: BB-4 step by step, then the BB-5 champion's run zooms out ----------
# n <= 107: the real BB-4 trace as a space-time diagram (tape across, time down), one step per tap.
# 108..127: BB-5's 47-million-step run, each tap doubles the time span (precomputed density grids).
# Beyond: the whole picture becomes one third of a larger whole (three copies, camera pulls back).

const DATA = preload("res://late_machines_data.gd")
const BB_TOP := 0.6
const BB_RH := 0.9
const BB_CWD := 1.62
const BB_SLOTS := [Vector2(36.0, 0.6), Vector2(18.0, 12.6), Vector2(54.0, 12.6)]


static func _busy(p, n: int, e: float) -> void:
	if n <= 107:
		var t0: float = maxf(0.0, float(n - 1) + e - 18.0) if n > 0 else 0.0
		_bb_rows(p, n, e, 1.2, 3.2, t0, 2.0, 1.0)
	elif n == 108:
		var ch: float = exp(lerpf(log(1.2), log(0.225), e))
		_bb_rows(p, 107, 1.0, ch, lerpf(3.2, 1.62, e), lerpf(89.0, 0.0, e), lerpf(2.0, BB_TOP, e), 1.0 - e)
		_bb_grid(p, 0, BB_CWD, 0.0, BB_RH, 36.0, BB_TOP, e, 1.0, 1)
	elif n <= 127:
		var k: int = n - 108
		var m: Array = DATA.META
		var a0: float = BB_CWD / float(m[2 * (k - 1) + 1])
		var a1: float = BB_CWD / float(m[2 * k + 1])
		_bb_grid(p, k - 1, lerpf(a0, a1, e), lerpf(float(m[2 * (k - 1)]), float(m[2 * k]), e), BB_RH * pow(2.0, -e), 36.0, BB_TOP, 1.0 - e, 1.0 - e, 1)
		_bb_grid(p, k, a1, float(m[2 * k]), BB_RH, 36.0, BB_TOP, e, 1.0, 1)
	else:
		_bb_gasket(p, n - 127, e)


# BB-4 rows 0..n; ch/cw cell size, t0 the time at the top row, y0 its y, al overall alpha.
static func _bb_rows(p, n: int, e: float, ch: float, cw: float, t0: float, y0: float, al: float) -> void:
	if al <= 0.0:
		return
	var hist: Dictionary = _bb_hist()
	var vals: Array = hist["vals"]
	var heads: Array = hist["heads"]
	var vlo: Array = hist["vlo"]
	var vhi: Array = hist["vhi"]
	var lo: int = hist["lo"]
	var mid: float = float(hist["rows"] - 1) * 0.5
	var gx: float = cw * 0.06
	var gy: float = ch * 0.1
	for t in range(maxi(0, int(floor(t0)) - 1), n + 1):
		var y: float = y0 + (float(t) - t0) * ch
		if y > 25.0 or y < -ch:
			continue
		var fresh: bool = t == n and n > 0
		var a: float = maxf(float(n - t) - (1.0 - e), 0.0)
		var ink: Color = _age(minf(a * 0.12, 3.0), GRAY)
		var f: float = al * (e if fresh else 1.0)
		var colv: PackedByteArray = vals[t]
		for r in range(vlo[t], vhi[t] + 1):
			var x: float = CX + (float(r) - mid) * cw
			p.box(x - cw * 0.5 + gx, y + gy, cw - 2.0 * gx, ch - 2.0 * gy, Color(ink if colv[r] != 0 else SHADE, f))
		var hr: float = float(heads[t] - lo)
		if fresh:
			hr = lerpf(float(heads[t - 1] - lo), hr, e)
		p.box(CX + (hr - mid) * cw - cw * 0.5, y + ch * 0.5 - ch * 0.18, cw, ch * 0.36, Color(GOLD.lerp(WHITE, clampf(a * 0.15, 0.0, 1.0)), 0.9 * f))


# One zoom level of the BB-5 run: 27 rows x 44 column-blocks of tape-ones density.
# a = screen units per tape cell, mid = tape cell at centre column, rh = row height, step = coarsening.
static func _bb_grid(p, k: int, a: float, mid: float, rh: float, cx: float, top: float, al: float, gold: float, step: int) -> void:
	if al <= 0.0:
		return
	var bc: int = DATA.META[2 * k + 1]
	var grid: String = DATA.GRIDS[k]
	var c0: float = float(DATA.META[2 * k]) - 22.0 * float(bc)
	var gap: float = 0.0
	for r in range(0, 27, step):
		var y: float = top + float(r) * rh
		if y > 25.0 or y + rh * float(step) < 0.0:
			continue
		var ink: Color = GRAY.lerp(GOLD, gold) if (r >= 14 or k == 0) else GRAY
		for c in range(0, 44, step):
			var d: float = 0.0
			for dr in range(step):
				for dc in range(step):
					if r + dr < 27 and c + dc < 44:
						d += float(grid.unicode_at((r + dr) * 44 + c + dc) - 48)
			d /= float(step * step)
			if d < 0.5:
				continue
			var x: float = cx + (c0 + float(c * bc) - mid) * a
			p.box(x, y + gap, float(bc * step) * a - gap, rh * float(step) - gap, Color(ink, al * (0.3 + 0.7 * d / 9.0)))


# W_g = three copies of W_(g-1), previous whole in slot g%3; W_0 = the full BB-5 picture.
static func _bb_sier(p, g: int, cx: float, top: float, w: float, age: float) -> void:
	if w < 2.6 or (g == 0 and w < 7.0):
		var ink: Color = _age(age, EDGE)
		p.box(cx - w * 0.46, top, w * 0.92, w / 3.0 * 0.9, Color(ink, 0.9))
		return
	if g == 0:
		var s: float = w / 72.0
		var step: int = 1 if w >= 30.0 else (2 if w >= 14.0 else 4)
		var meta: Array = DATA.META
		_bb_grid(p, 19, BB_CWD / float(meta[39]) * s, float(meta[38]), BB_RH * s, cx, top, 1.0, clampf(1.0 - age * 0.5, 0.0, 1.0), step)
		return
	var slot: int = g % 3
	for i in range(3):
		var c: Vector2 = BB_SLOTS[i]
		_bb_sier(p, g - 1, cx + (c.x - 36.0) * w / 72.0, top + (c.y - BB_TOP) * w / 72.0, w * 0.5, age + 1.0 if i == slot else 0.0)


static func _bb_gasket(p, m: int, e: float) -> void:
	var slot: int = m % 3
	var c: Vector2 = BB_SLOTS[slot]
	_bb_sier(p, m - 1, lerpf(36.0, c.x, e), lerpf(BB_TOP, c.y, e), lerpf(72.0, 36.0, e), e)
	for i in range(3):
		if i == slot:
			continue
		var q: Vector2 = BB_SLOTS[i]
		_bb_sier(p, m - 1, q.x, q.y + 6.0 * (1.0 - e), 36.0 * e, 0.0)




# ---------- 37 oracle beaver: every lit cell of a space-time diagram is itself the whole diagram ----------
# The tile is the BB-2 run (6 steps, 7 rows x 4 tape cells). Camera dives into one lit cell per level, 3 taps a level.

const OR_PER := 3.0
const OR_H0 := 22.0
const OR_ZOOM := 7.0


static func _or_tile() -> Array:
	if _cache.has("or"):
		return _cache["or"]
	var rule: Array = ["1RB", "1LB", "1LA", "1RZ"]
	var tape: Dictionary = {}
	var head: int = 0
	var state: int = 0
	var snaps: Array = [{}]
	for i in range(6):
		var ins: String = rule[state * 2 + int(tape.get(head, 0))]
		tape[head] = int(ins[0])
		head += 1 if ins[1] == "R" else -1
		state = "AB".find(ins[2])
		snaps.append(tape.duplicate())
	var lit: Array[Vector2i] = []
	for t in range(snaps.size()):
		for pos: int in snaps[t]:
			if (snaps[t] as Dictionary)[pos] == 1:
				lit.append(Vector2i(pos + 2, t))
	_cache["or"] = lit
	return lit


# Offset (in tile heights) of the cell the camera dives into from tile level l.
static func _or_p(l: int, lit: Array) -> Vector2:
	var c: Vector2i = lit[(l * 5 + 3) % lit.size()]
	return Vector2((float(c.x) - 1.5) * 0.5, (float(c.y) - 3.0) / 7.0)


static func _oracle(p, n: int, e: float) -> void:
	var lit: Array = _or_tile()
	var u: float = float(n - 1 if n > 0 else 0) + (e if n > 0 else 0.0)
	u = maxf(u, 0.0) / OR_PER
	var m: int = int(floor(u))
	var f: float = u - float(m)
	var z: float = OR_H0 * pow(OR_ZOOM, f)
	var focus: Vector2 = _or_p(m, lit) * ((1.0 - pow(OR_ZOOM, -f)) / (1.0 - 1.0 / OR_ZOOM))
	var first: int = maxi(0, m - 2)
	var cc: Vector2 = Vector2.ZERO
	var s: float = 1.0
	for l in range(m - 1, first - 1, -1):
		s *= OR_ZOOM
		cc -= _or_p(l, lit) * s
	var c: Vector2 = Vector2(CX, CY) + (cc - focus) * z
	_or_draw(p, lit, first, c.x, c.y, s * z, u, 1.0)


static func _or_draw(p, lit: Array, l: int, cx: float, cy: float, h: float, u: float, al: float) -> void:
	if absf(cx - CX) - h > 40.0 or absf(cy - CY) - h * 0.5 > 14.0:
		return
	var ink: Color = _age(maxf(u - float(l), 0.0), GRAY)
	var cw: float = h * 0.5
	var ch: float = h / 7.0
	var g: float = minf(cw, ch) * 0.08
	var kid: float = clampf((ch - 1.6) / 1.0, 0.0, 1.0)
	for c: Vector2i in lit:
		var x: float = cx + (float(c.x) - 1.5) * cw
		var y: float = cy + (float(c.y) - 3.0) * ch
		if absf(x - CX) - cw * 0.5 > 38.0 or absf(y - CY) - ch * 0.5 > 13.0:
			continue
		if kid < 1.0:
			p.box(x - cw * 0.5 + g, y - ch * 0.5 + g, cw - 2.0 * g, ch - 2.0 * g, Color(ink, al * (1.0 - kid)))
		if kid > 0.0:
			_or_draw(p, lit, l + 1, x, y, ch, u, al * kid)


# ---------- 36 beeping beaver: a head runs the tape and beeps at the end of each run ----------
# Every tap the run is longer (alternating sides) and the beep rings at its tip
# are wider and ring longer; earlier beeps stay as faint echo rings.

const BP_ECHOES := 8
const BP_RUN := 0.55


static func _bp_tip(k: int) -> Vector2:
	var run: float = 32.0 * (1.0 - pow(0.8, float(k + 1)))
	return Vector2(CX + run * (1.0 if k % 2 == 0 else -1.0), CY)


static func _bp_ring(p, at: Vector2, r: float, ink: Color) -> void:
	const SEG := 28
	for i in range(SEG):
		var t0: float = TAU * float(i) / SEG
		var t1: float = TAU * float(i + 1) / SEG
		p.stroke(at + Vector2(cos(t0), sin(t0)) * r, at + Vector2(cos(t1), sin(t1)) * r, ink)


static func _beeping(p, n: int, e: float) -> void:
	var k: int = n - 1
	var run: float = smoothstep(0.0, 1.0, e / BP_RUN)
	var ring: float = clampf((e - BP_RUN) / (1.0 - BP_RUN), 0.0, 1.0)
	# tape: two rails with cell ticks; cells the head has crossed are inked
	var reach: float = 0.0 if n <= 0 else absf(_bp_tip(maxi(k, 0)).x - CX)
	p.stroke(Vector2(1.0, CY - 0.9), Vector2(71.0, CY - 0.9), GRAY)
	p.stroke(Vector2(1.0, CY + 0.9), Vector2(71.0, CY + 0.9), GRAY)
	for c in range(-17, 18):
		var x: float = CX + float(c) * 2.0
		p.stroke(Vector2(x, CY - 0.9), Vector2(x, CY + 0.9), EDGE)
		if absf(x - CX) < reach - 1.0 and n > 1:
			p.box(x - 0.7, CY - 0.5, 1.4, 1.0, Color(GRAY, 0.35))
	# echoes of earlier beeps
	for j in range(maxi(0, k - BP_ECHOES), k):
		var age: float = float(k - j)
		var at: Vector2 = _bp_tip(j)
		var r: float = 3.0 + 1.1 * float(mini(j, 8))
		_bp_ring(p, at, r, Color(GRAY.lerp(EDGE, clampf(age / 4.0, 0.0, 1.0)), 0.5 / age))
	if n <= 0:
		p.dot(CX, CY, GOLD, 1.0)
		return
	var from: Vector2 = _bp_tip(k - 1) if k > 0 else Vector2(CX, CY)
	var tip: Vector2 = _bp_tip(k)
	var head: Vector2 = Vector2(lerpf(CX, tip.x, run), CY)
	if k > 0 and run < 1.0:
		p.stroke(Vector2(lerpf(from.x, CX, run), CY), Vector2(CX, CY), Color(GRAY, 1.0 - run))
	p.line(p.origin + Vector2(lerpf(CX, head.x, 0.35 * (1.0 - ring)), CY) * p.unit, p.origin + head * p.unit, Color(GOLD, 0.9 - 0.6 * ring), p.unit * 0.7)
	p.dot(head.x, head.y, GOLD.lerp(WHITE, 1.0 - ring), 1.0)
	if ring <= 0.0:
		return
	var rmax: float = 3.0 + 1.1 * float(mini(k, 8))
	var hold: float = 1.0 + 0.35 * float(mini(k, 8))
	for i in range(3):
		var t: float = ring - float(i) * 0.18
		if t <= 0.0:
			continue
		var fade: float = pow(1.0 - minf(t, 1.0), 1.0 / hold)
		_bp_ring(p, tip, rmax * t, Color(GOLD, fade * (1.0 - 0.25 * float(i))))


# ---------- 38 Rayo: a formula of strokes grows symbol by symbol; every variable arcs back to its quantifier ----------

const RY_X := 64.0
const RY_Y := 18.0
const RY_SLOT := 6.0
const RY_GLYPHS := [
	[[0, 0, 1, 0], [1, 0, 1, 1], [1, 1, 0, 1], [1, 0.5, 0.2, 0.5]],
	[[0.5, 0.1, 0.9, 0.3], [0.9, 0.3, 0.9, 0.7], [0.9, 0.7, 0.5, 0.9], [0.5, 0.9, 0.1, 0.7], [0.1, 0.7, 0.1, 0.3], [0.1, 0.3, 0.5, 0.1]],
	[[0.8, 0, 0.3, 0.25], [0.3, 0.25, 0.3, 0.75], [0.3, 0.75, 0.8, 1]],
	[[0.2, 0, 0.7, 0.25], [0.7, 0.25, 0.7, 0.75], [0.7, 0.75, 0.2, 1]],
	[[1, 0.05, 0.3, 0.05], [0.3, 0.05, 0, 0.5], [0, 0.5, 0.3, 0.95], [0.3, 0.95, 1, 0.95], [0, 0.5, 1, 0.5]],
	[[0, 0.3, 1, 0.3], [0, 0.7, 1, 0.7]],
	[[0, 1, 0.5, 0], [0.5, 0, 1, 1]],
	[[0, 0.35, 1, 0.35], [1, 0.35, 1, 0.85]],
]


static func _ry_tok(i: int) -> int:
	match i % 8:
		0: return 0
		1, 3, 5: return 1
		2: return 2
		4: return 4 if _h(i, 1, 5) < 0.5 else 5
		6: return 6 if _h(i, 2, 5) < 0.6 else 7
	return 3


# Index of the quantifier a variable symbol is bound by (-1 for other symbols).
static func _ry_bind(i: int) -> int:
	var pos: int = i % 8
	if pos == 1:
		return i - 1
	if pos == 3 or pos == 5:
		return 8 * (i / 8 - int(_h(i, 3, 9) * float(mini(i / 8 + 1, 6))))
	return -1


static func _ry_x(a: float) -> float:
	if a <= 5.0:
		return RY_X - RY_SLOT * a
	return RY_X - 30.0 - 9.0 * log(1.0 + (a - 5.0) / 2.0)


static func _ry_s(a: float) -> float:
	return 1.0 if a <= 5.0 else 1.0 / (1.0 + (a - 5.0) / 2.0)


static func _rayo(p, n: int, e: float) -> void:
	if n == 0:
		p.dot(RY_X, RY_Y, EDGE, 0.35)
		return
	for i in range(n - 1, -1, -1):
		var a: float = float(n - 1 - i) - (1.0 - e)
		var x: float = _ry_x(a)
		if x < 1.0:
			break
		var s: float = _ry_s(a)
		var fresh: bool = i == n - 1
		var ink: Color = _age(maxf(a, 0.0) * 0.35, EDGE)
		var gh: float = 6.0 * s
		var part: float = e if fresh else 1.0
		if s < 0.25:
			p.dot(x, RY_Y, ink, 0.25)
		else:
			var segs: Array = RY_GLYPHS[_ry_tok(i)]
			var cut: float = part * float(segs.size())
			for k in range(segs.size()):
				var q: Array = segs[k]
				var t: float = clampf(cut - float(k), 0.0, 1.0)
				if t <= 0.0:
					break
				var o: Vector2 = Vector2(x - 0.31 * gh, RY_Y - gh * 0.5)
				var p0: Vector2 = o + Vector2(q[0], q[1]) * Vector2(0.62 * gh, gh)
				var p1: Vector2 = o + Vector2(q[2], q[3]) * Vector2(0.62 * gh, gh)
				p.stroke(p0, p0.lerp(p1, t), ink)
		var b: int = _ry_bind(i)
		if b < 0:
			continue
		var xb: float = _ry_x(float(n - 1 - b) - (1.0 - e))
		if x - xb < 0.5:
			continue
		var yb: float = RY_Y - 3.0 * s - 0.6
		var ry: float = clampf((x - xb) * 0.45, 0.5, 13.0)
		var prev: Vector2 = Vector2(xb, yb)
		var arc_ink: Color = _age(maxf(a, 0.0) * 0.3, EDGE)
		for k in range(1, 13):
			var t: float = float(k) / 12.0
			if fresh and t > e:
				break
			var cur: Vector2 = Vector2(lerpf(xb, x, t), yb - ry * sin(PI * t))
			p.stroke(prev, cur, arc_ink)
			prev = cur
