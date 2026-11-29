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
		"oracle_beaver": _nest(p, 37, m, m, Vector2(CX, CY), 1.0, e)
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


# ---------- 35 busy beaver: the real BB-4 space-time trace, then zoom out ----------

const BB_CW := 0.64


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


# Columns 0..n of the trace, centred on the axis; c/sc place and scale the whole picture.
static func _bb_base(p, n: int, e: float, c: Vector2, sc: float, age_off: float) -> void:
	var hist: Dictionary = _bb_hist()
	var vals: Array = hist["vals"]
	var heads: Array = hist["heads"]
	var vlo: Array = hist["vlo"]
	var vhi: Array = hist["vhi"]
	var lo: int = hist["lo"]
	var rows: int = hist["rows"]
	var cw: float = BB_CW * sc
	var ch: float = minf(2.2, 21.0 / float(rows)) * sc
	var cam: float = lerpf(float(maxi(n - 1, 0)) * 0.5, float(n) * 0.5, e) if n > 0 else 0.0
	var gx: float = cw * 0.06
	var gy: float = ch * 0.1
	for col in range(n + 1):
		var x: float = c.x + (float(col) - cam) * cw
		if absf(x - c.x) > 38.0 * sc:
			continue
		var fresh: bool = col == n and n > 0
		var ca: float = maxf(float(n - col) - 1.0 + e, 0.0)
		var ink: Color = _age(minf(ca * 0.45, 3.0) + age_off, GRAY)
		var al: float = e if fresh else 1.0
		var y0: float = c.y - float(rows) * 0.5 * ch
		var colv: PackedByteArray = vals[col]
		for r in range(vlo[col], vhi[col] + 1):
			var one: bool = colv[r] != 0
			p.box(x - cw * 0.5 + gx, y0 + float(r) * ch + gy, cw - 2.0 * gx, ch - 2.0 * gy, Color(ink if one else SHADE, al))
		var hr: float = float(heads[col] - lo)
		if fresh:
			hr = lerpf(float(heads[col - 1] - lo), hr, e)
		var hink: Color = GOLD.lerp(WHITE, clampf(ca * 0.3 + age_off * 0.3, 0.0, 1.0))
		p.box(x - cw * 0.5, y0 + (hr + 0.5) * ch - ch * 0.18, cw, ch * 0.36, Color(hink, 0.9))


static func _busy(p, n: int, e: float) -> void:
	if n <= 107:
		_bb_base(p, n, e, Vector2(CX, CY), 1.0, 0.0)
	else:
		_nest(p, 35, n - 107, n - 107, Vector2(CX, CY), 1.0, e)


# ---------- nested pull-back (busy beaver past the proof, oracle beaver) ----------
# Each level is a field of cells around a hole; the whole previous level shrinks into the hole.

static func _nest_cfg(kind: int) -> Array:
	# gx, gy, hx, hy, frame height, lit probability, hole ratio
	if kind == 35:
		return [24, 8, 6, 2, 22.0, 0.5, 0.25]
	return [9, 3, 3, 1, 21.0, 0.8, 1.0 / 3.0]


static func _nest(p, kind: int, lvl: int, top: int, c: Vector2, sc: float, e: float) -> void:
	if sc * 72.0 < 0.5:
		return
	var cfg: Array = _nest_cfg(kind)
	var fh: float = cfg[4]
	var age: float = maxf(float(top - lvl) - 0.5 + e, 0.0)
	if lvl == 0:
		if kind == 35:
			_bb_base(p, 107, 1.0, c, sc, age)
		else:
			p.box(c.x - 36.0 * sc, c.y - fh * 0.5 * sc, 72.0 * sc, fh * sc, _age(age, GRAY))
		return
	var ratio: float = cfg[6]
	var child: float = sc * (pow(ratio, e) if lvl == top else ratio)
	var gx: int = cfg[0]
	var gy: int = cfg[1]
	var cw: float = 72.0 * sc / float(gx)
	var ch: float = fh * sc / float(gy)
	var gap: float = minf(cw, ch) * 0.09
	var ink: Color = _age(age, GRAY)
	for j in range(gy):
		for i in range(gx):
			var mx: float = c.x - 36.0 * sc + (float(i) + 0.5) * cw
			var my: float = c.y - fh * 0.5 * sc + (float(j) + 0.5) * ch
			if absf(mx - c.x) < 36.0 * child and absf(my - c.y) < fh * 0.5 * child:
				continue
			if _h(lvl, i, j) < float(cfg[5]):
				p.box(mx - cw * 0.5 + gap, my - ch * 0.5 + gap, cw - 2.0 * gap, ch - 2.0 * gap, Color(ink, 0.5 + 0.5 * _h(j, i, lvl + 99)))
	_nest(p, kind, lvl - 1, top, c, child, e)


# ---------- 36 beeping beaver: a spiral of beeps; every tap the camera pulls back ----------

static func _spi_ln(u: float) -> float:
	var j: int = int(floor(u))
	var s: float = 0.0
	for k in range(mini(j, 40)):
		s += log(1.6 + 0.08 * float(k))
	if j > 40:
		s += float(j - 40) * log(4.8)
	return s + (u - float(j)) * log(1.6 + 0.08 * float(mini(j, 40)))


static func _beeping(p, n: int, e: float) -> void:
	const PER_TURN := 20
	var umax: float = float(n) - 1.0 + e if n > 0 else 0.0
	var rt: float = 33.0 * clampf(umax / 2.0, 0.0, 1.0)
	var lmax: float = _spi_ln(umax)
	var top: int = int(floor(umax * PER_TURN + 0.0001))
	var drawn: Array = []
	var cut: int = 0
	for i in range(top, -1, -1):
		var u: float = float(i) / float(PER_TURN)
		var ratio: float = exp(_spi_ln(u) - lmax)
		if ratio < 0.008:
			cut = i + 1
			break
		drawn.append([u, ratio])
	# turns that shrank into the middle remain as one dim point each
	var folded: int = cut / PER_TURN
	for i in range(mini(folded, 900)):
		var r: float = 0.5 * sqrt(float(i) + 0.5)
		var a: float = float(i) * 2.39996
		p.dot(CX + cos(a) * r * 2.2, CY + sin(a) * r * 0.95, GRAY if i == folded - 1 else EDGE, 0.22)
	for it in range(drawn.size() - 1, -1, -1):
		var u: float = drawn[it][0]
		var rr: float = rt * float(drawn[it][1])
		var th: float = TAU * u + 0.6
		var turns: float = umax - u
		var ink: Color = _age(turns, GRAY).lerp(EDGE, clampf((turns - 3.0) / 3.0, 0.0, 1.0))
		p.dot(CX + cos(th) * rr, CY + sin(th) * rr * 0.34, ink, clampf(0.03 * rr, 0.22, 1.0))
	if drawn.size() > 0:
		var tu: float = drawn[0][0]
		var tth: float = TAU * tu + 0.6
		var tip: Vector2 = Vector2(CX + cos(tth) * rt, CY + sin(tth) * rt * 0.34)
		p.dot(tip.x, tip.y, GOLD.lerp(WHITE, 1.0 - e), 1.15)
		if e < 0.999 and n > 0:
			var rad: float = 0.8 + 3.2 * e
			for k in range(10):
				var t0: float = TAU * float(k) / 10.0
				var t1: float = TAU * float(k + 1) / 10.0
				p.stroke(tip + Vector2(cos(t0), sin(t0)) * rad, tip + Vector2(cos(t1), sin(t1)) * rad, Color(GOLD, 1.0 - e))


# ---------- 38 Rayo: every symbol is a new tile, filling space outward ----------

static func _rayo_order() -> Array:
	if _cache.has("rayo"):
		return _cache["rayo"]
	var cells: Array = []
	for j in range(-11, 12):
		for i in range(-30, 31):
			cells.append(Vector3((float(i) / 2.9) * (float(i) / 2.9) + float(j * j), float(i), float(j)))
	cells.sort_custom(func(a: Vector3, b: Vector3) -> bool:
		if a.x != b.x:
			return a.x < b.x
		return a.z < b.z if a.z != b.z else a.y < b.y)
	_cache["rayo"] = cells
	return cells


static func _rayo_scale(cells: Array, k: int) -> float:
	return minf(1.0, 5.0 / sqrt(maxf((cells[mini(k, cells.size() - 1)] as Vector3).x, 1.0)))


static func _rayo(p, n: int, e: float) -> void:
	if n == 0:
		p.dot(CX, CY, EDGE, 0.35)
		return
	var cells: Array = _rayo_order()
	var cnt: int = mini(n, cells.size())
	var s: float = _rayo_scale(cells, cnt - 1)
	if cnt > 1:
		s = lerpf(_rayo_scale(cells, cnt - 2), s, e)
	var pitch: float = 2.4 * s
	var sub: float = 0.68 * s
	for k in range(cnt):
		var cell: Vector3 = cells[k]
		var mid: Vector2 = Vector2(CX + cell.y * pitch, CY + cell.z * pitch)
		var fresh: bool = k == cnt - 1 and n <= cells.size()
		var a: float = maxf(float(cnt - 1 - k) - 0.5 + e, 0.0)
		var ink: Color = _age(a, GRAY).lerp(EDGE, clampf((a - 15.0) / 120.0, 0.0, 0.75))
		var z: float = lerpf(1.6, 1.0, e) if fresh else 1.0
		if fresh:
			ink.a = e
		var lit: int = 0
		for q in range(6):
			var on: bool = _h(k, q, 7) < 0.5
			var col: int = q / 3
			var row: int = q % 3
			if lit == 0 and q == 5:
				on = true
			if not on:
				continue
			lit += 1
			var cols: Array = [1] if col == 1 else [col, 2 - col]
			for mc: int in cols:
				p.box(mid.x + (float(mc) - 1.5) * sub * z + sub * 0.1, mid.y + (float(row) - 1.5) * sub * z + sub * 0.1, sub * z * 0.82, sub * z * 0.82, ink)
