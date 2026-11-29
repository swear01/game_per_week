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


const GRAHAM_MS := 200.0


static func _graham(p, n: int, phase: float, _machine: Dictionary) -> void:
	if n <= 0:
		_graham_bars(p, 36.0, 8.0, 4, GOLD)
		return
	var t: float = clampf(phase, 0.0, 1.0)
	if n == 1:
		var split_t: float = clampf(t / 0.55, 0.0, 1.0)
		var s: float = split_t * split_t * (3.0 - 2.0 * split_t)
		if s > 0.0:
			_graham_bars(p, 11.5, 9.0, 3, Color(GRAY, s))
			_graham_bars(p, 42.5, 9.0, 3, Color(GRAY, s))
		for i in range(4):
			var tx: float = 21.0 + float(i) * 4.0
			if split_t >= 1.0:
				_graham_up(p, tx, 8.8, GOLD)
			else:
				var cx: float = lerpf(36.0, tx, s)
				var cy: float = lerpf(8.5 + float(i) * 2.1, 11.8, s)
				var bw1: float = lerpf(5.0, 0.65, s)
				var bh1: float = lerpf(1.0, 6.0, s)
				p.box(cx - bw1 * 0.5, cy - bh1 * 0.5, bw1, bh1, GOLD)
				if s > 0.55:
					_graham_up(p, cx, cy - bh1 * 0.5, Color(GOLD, (s - 0.55) / 0.45))
		var e1: float = clampf((t - 0.55) / 0.45, 0.0, 1.0)
		if e1 > 0.0:
			var g1: float = e1 * (2.0 - e1)
			_graham_right(p, 48.0, 11.6, 6.0 * g1, GRAY)
			p.box(57.0, 9.1, 7.0 * g1, 5.0, GOLD)
		return
	_graham_bars(p, 11.5, 9.0, 3, GRAY)
	_graham_bars(p, 42.5, 9.0, 3, GRAY)
	var loop_t: float = clampf(t / 0.6, 0.0, 1.0)
	var u: float = loop_t * (2.0 - loop_t)
	var emit_t: float = clampf((t - 0.6) / 0.4, 0.0, 1.0)
	var wake_a: float = 1.0 - clampf(emit_t / 0.65, 0.0, 1.0)
	if u > 0.0 and wake_a > 0.0:
		_graham_wake(p, u * 50.4, Color(EDGE, wake_a))
	if n == 2 and loop_t < 1.0:
		for i in range(4):
			_graham_up(p, lerpf(21.0 + float(i) * 4.0, 23.0, u), 8.8, GOLD if i == 0 else Color(GOLD, 1.0 - u))
	else:
		_graham_up(p, 23.0, 8.8, GOLD if emit_t <= 0.0 else WHITE.lerp(GOLD, emit_t))
		if n >= 3 and loop_t < 1.0 and u < 1.0:
			p.box(26.5, 7.2, 6.0, 3.6, Color(GRAY, 1.0 - clampf((u - 0.55) / 0.45, 0.0, 1.0)))
	_graham_right(p, 48.0, 11.6, 6.0, GRAY if emit_t <= 0.0 else GOLD.lerp(GRAY, emit_t))
	if loop_t < 1.0:
		var d: float = u * 50.4
		var at: Vector2 = Vector2(60.5, 11.6 + d) if d <= 8.4 else (Vector2(60.5 - (d - 8.4), 20.0) if d <= 39.4 else Vector2(29.5, 20.0 - (d - 39.4)))
		var bw: float = lerpf(7.0, 6.0, u)
		var bh: float = lerpf(5.0, 3.6, u)
		p.box(at.x - bw * 0.5, at.y - bh * 0.5, bw, bh, GOLD)
	else:
		p.box(26.5, 7.2, 6.0, 3.6, WHITE.lerp(GOLD, clampf(emit_t / 0.35, 0.0, 1.0)).lerp(GRAY, emit_t))
		if emit_t > 0.0 and emit_t < 0.55:
			p.dot(lerpf(48.0, 54.0, emit_t / 0.55), 11.6, WHITE, 0.9)
		var g: float = clampf(emit_t / 0.85, 0.0, 1.0)
		p.box(57.0, 9.1, 7.0 * g * (2.0 - g), 5.0, GOLD)


static func _graham_bars(p, cx: float, top: float, count: int, ink: Color) -> void:
	for i in range(count):
		p.box(cx - 2.5, top + float(i) * 2.1, 5.0, 1.0, ink)


static func _graham_up(p, x: float, y: float, ink: Color) -> void:
	var tip: Vector2 = Vector2(x, y)
	p.stroke(Vector2(x, y + 6.0), tip, ink)
	p.stroke(tip + Vector2(-1.3, 1.7), tip, ink)
	p.stroke(tip + Vector2(1.3, 1.7), tip, ink)


static func _graham_right(p, x: float, y: float, w: float, ink: Color) -> void:
	var tip: Vector2 = Vector2(x + w, y)
	var k: float = minf(1.5, w * 0.4)
	p.stroke(Vector2(x, y), tip, ink)
	p.stroke(tip - Vector2(k, k), tip, ink)
	p.stroke(tip - Vector2(k, -k), tip, ink)


static func _graham_wake(p, d: float, ink: Color) -> void:
	if d <= 2.5:
		return
	p.stroke(Vector2(60.5, 14.1), Vector2(60.5, minf(11.6 + d, 20.0)), ink)
	if d > 8.4:
		p.stroke(Vector2(60.5, 20.0), Vector2(maxf(60.5 - (d - 8.4), 29.5), 20.0), ink)
	if d > 39.4:
		p.stroke(Vector2(29.5, 20.0), Vector2(29.5, maxf(20.0 - (d - 39.4), 10.8)), ink)


const CONWAY_MS := 170.0


static func _conway_buried_h(c: int) -> float:
	var buried: int = c - 4
	if buried <= 0:
		return 0.0
	return clampf(log(float(buried) + 1.0) / log(1000000.0) * 5.6, 0.0, 5.6)


static func _conway_arrow(p, x: float, y: float, w: float, ink: Color) -> void:
	p.stroke(Vector2(x, y), Vector2(x + w, y), ink)
	p.stroke(Vector2(x + w - 1.6, y - 1.3), Vector2(x + w, y), ink)
	p.stroke(Vector2(x + w - 1.6, y + 1.3), Vector2(x + w, y), ink)


static func _conway_arc_pt(s: float) -> Vector2:
	if s <= 5.5:
		return Vector2(61.5, 15.5 + s)
	if s <= 22.5:
		return Vector2(61.5 - (s - 5.5), 21.0)
	return Vector2(44.5, 21.0 - (s - 22.5))


static func _conway_arc(p, s0: float, s1: float, ink: Color) -> void:
	var a: float = clampf(s0, 0.0, 28.0)
	var b: float = clampf(s1, 0.0, 28.0)
	if b <= a + 0.1:
		return
	var k1: float = clampf(5.5, a, b)
	var k2: float = clampf(22.5, a, b)
	if k1 > a + 0.01:
		p.stroke(_conway_arc_pt(a), _conway_arc_pt(k1), ink)
	if k2 > k1 + 0.01:
		p.stroke(_conway_arc_pt(k1), _conway_arc_pt(k2), ink)
	if b > k2 + 0.01:
		p.stroke(_conway_arc_pt(k2), _conway_arc_pt(b), ink)


static func _conway(p, n: int, phase: float, _machine: Dictionary) -> void:
	var t: float = clampf(phase, 0.0, 1.0) if n > 0 else 0.0
	var c_prev: int = maxi(n, 1)
	var c_next: int = c_prev + 1 if n > 0 else 1
	var lift: float = clampf((t - 0.52) / 0.48, 0.0, 1.0)
	var e: float = lift * lift * (3.0 - 2.0 * lift)
	var arrow_ink: Color = GOLD if (t > 0.04 and t < 0.52) else EDGE
	for slot in range(3):
		_conway_arrow(p, 15.5 + float(slot) * 17.0, 12.5, 7.0, arrow_ink)
	for k in range(3):
		var by: float = 14.0 - float(k) * 2.0
		p.box(8.0, by, 5.0, 1.0, GRAY)
		p.box(25.0, by, 5.0, 1.0, GRAY)
		if k < 2:
			p.box(59.0, by, 5.0, 1.0, GRAY)
	var top_w: float = (1.0 - clampf(t / 0.16, 0.0, 1.0)) if t < 0.5 else clampf((t - 0.76) / 0.24, 0.0, 1.0)
	if top_w > 0.05:
		p.box(61.5 - 2.5 * top_w, 10.0, 5.0 * top_w, 1.0, GOLD if (t > 0.0 and t < 0.5) else GRAY)
	_conway_arc(p, 0.0, 28.0, EDGE)
	var head_s: float = clampf(t / 0.62, 0.0, 1.0) * 28.0
	var tail_s: float = clampf((t - 0.28) / 0.62, 0.0, 1.0) * 28.0
	_conway_arc(p, tail_s, head_s, GOLD)
	var tip_ink: Color = GOLD if (head_s >= 27.5 and tail_s < 27.5) else EDGE
	p.stroke(Vector2(43.2, 16.9), Vector2(44.5, 15.5), tip_ink)
	p.stroke(Vector2(45.8, 16.9), Vector2(44.5, 15.5), tip_ink)
	var h_cur: float = lerpf(_conway_buried_h(c_prev), _conway_buried_h(c_next), e)
	if h_cur > 0.05:
		p.box(42.0, 7.0 - h_cur, 5.0, h_cur, GRAY)
		p.box(42.7, 7.0 - h_cur - 0.85, 3.6, 0.4, EDGE)
	for k in range(mini(c_prev, 4)):
		if k == 3 and c_prev >= 4 and lift > 0.0:
			var fh: float = lerpf(1.0, 0.0, e)
			if fh > 0.05:
				p.box(42.0, lerpf(8.0, 7.0, e), 5.0, fh, GOLD)
		else:
			p.box(42.0, 14.0 - float(k) * 2.0 - 2.0 * e, 5.0, 1.0, GOLD)
	if lift > 0.0:
		var new_w: float = lerpf(1.8, 5.0, e)
		p.box(44.5 - 0.5 * new_w, lerpf(15.5, 14.0, e), new_w, 1.0, WHITE if lift < 0.72 else GOLD)


const BOWERS_MS := 180.0


static func _bowers_bracket(p, x: float, y0: float, y1: float, serif: float, ink: Color) -> void:
	p.stroke(Vector2(x, y0), Vector2(x, y1), ink)
	p.stroke(Vector2(x, y0), Vector2(x + serif, y0), ink)
	p.stroke(Vector2(x, y1), Vector2(x + serif, y1), ink)


static func _bowers_bar(p, x: float, w: float, h: float, ink: Color) -> void:
	if h > 0.1:
		p.box(x, 12.5 - 0.5 * h, w, h, ink)


static func _bowers_pw(m: int) -> float:
	return 10.2 + clampf(2.0 * (log(float(m)) / log(10.0) - 0.903), 0.0, 5.8)


static func _bowers_irx(k: int) -> float:
	return 9.4 + float(k + 1) * 2.2 if k <= 6 else 14.6 + _bowers_pw(k + 2)


static func _bowers_orx(k: int) -> float:
	return clampf(57.5 + log(float(k + 2)) / log(10.0) * 3.8, 59.0, 69.5)


static func _bowers(p, n: int, phase: float, _machine: Dictionary) -> void:
	var t: float = clampf(phase, 0.0, 1.0)
	var u: float = 0.0 if n == 0 else clampf(t / 0.50, 0.0, 1.0)
	var ilx: float = lerpf(32.2, 4.0, u) if n <= 1 else 4.0
	var irx: float = lerpf(39.8, 13.8, u) if n <= 1 else lerpf(_bowers_irx(n - 1), _bowers_irx(n), u)
	_bowers_bracket(p, ilx, 8.0, 17.0, 1.8, EDGE)
	_bowers_bracket(p, irx, 8.0, 17.0, -1.8, EDGE)
	if n <= 6:
		var prev_m: int = maxi(n, 1) + 1
		for i: int in range(prev_m):
			_bowers_bar(p, ilx + 2.0 + float(i) * 2.2, 1.4, 5.0, GOLD.lerp(GRAY, u) if (n <= 1 or i == prev_m - 1) else GRAY)
		_bowers_bar(p, ilx + 2.0 + float(prev_m) * 2.2, 1.4, 5.0 * u, WHITE.lerp(GOLD, u))
	else:
		var pw0: float = 10.2 if n == 7 else _bowers_pw(n + 1)
		var pw: float = lerpf(pw0, _bowers_pw(n + 2), u)
		var c0: int = 5 if n == 7 else mini(14, 5 + int(log(float(n + 1)) / log(10.0) * 3.0))
		var c1: int = mini(14, 5 + int(log(float(n + 2)) / log(10.0) * 3.0))
		if n == 7:
			for i: int in range(5):
				_bowers_bar(p, 6.0 + float(i) * 2.2, 1.4, 5.0 * (1.0 - u), GRAY)
		var cf: float = lerpf(float(c0), float(c1), u)
		for i: int in range(c1):
			var ph: float = 5.0 * u if (n == 7 or i >= c0) else 5.0
			var sx: float = 6.0 + float(i) * (pw - 0.6) / maxf(cf - 1.0, 1.0)
			_bowers_bar(p, sx, 0.6, ph, EDGE)
		_bowers_bar(p, lerpf(6.8 + pw0, 6.0 + pw - 0.6, u), 1.4, 5.0 * (1.0 - u), GRAY)
		for i: int in range(2):
			_bowers_bar(p, lerpf(9.0 + pw0, 6.8 + pw, u) + float(i) * 2.2, 1.4, 5.0, GOLD.lerp(GRAY, u) if i == 1 else GRAY)
		_bowers_bar(p, 11.2 + pw, 1.4, 5.0 * u, WHITE.lerp(GOLD, u))
	if n == 0:
		return
	var ax0: float = irx + 2.0
	var pu: float = clampf((t - 0.20) / 0.50, 0.0, 1.0)
	var px: float = lerpf(ax0, 38.0, pu)
	if n > 1 or pu > 0.0:
		var tip: float = px if n == 1 else 38.0
		var ai: Color = GOLD.lerp(EDGE, clampf((t - 0.70) / 0.30, 0.0, 1.0)) if n == 1 else EDGE.lerp(GOLD, sin(pu * PI))
		p.stroke(Vector2(ax0, 12.5), Vector2(tip, 12.5), ai)
		var hd: float = 1.6 * clampf(pu * 2.5, 0.0, 1.0) if n == 1 else 1.6
		if hd > 0.2:
			p.stroke(Vector2(tip - hd, 12.5 - hd), Vector2(tip, 12.5), ai)
			p.stroke(Vector2(tip - hd, 12.5 + hd), Vector2(tip, 12.5), ai)
		if pu > 0.0 and pu < 1.0:
			p.dot(px, 12.5, WHITE, 0.85)
	var ow: float = clampf((t - 0.35) / 0.65, 0.0, 1.0)
	if n == 1 and ow <= 0.0:
		return
	var orx: float = lerpf(42.0, _bowers_orx(1), ow) if n == 1 else lerpf(_bowers_orx(n - 1), _bowers_orx(n), ow) + sin(ow * PI) * 2.0
	_bowers_bracket(p, 40.0, 6.5, 18.5, 2.2, GOLD)
	_bowers_bracket(p, orx, 6.5, 18.5, -2.2, GOLD.lerp(WHITE, sin(ow * PI) * 0.55))
	var wave: float = ow * 4.5
	var act: bool = ow > 0.0 and ow < 1.0
	var l0: int = 1 if n < 4 else (2 if n < 201 else 3)
	var l1: int = 1 if n < 3 else (2 if n < 200 else 3)
	for i: int in range(l1):
		var bx: float = 42.4 + float(i) * 2.6
		var rh: float = 7.0 * (clampf((orx - bx - 1.5) / 3.5, 0.0, 1.0) if n == 1 else (ow if i >= l0 else 1.0))
		var gl: float = clampf(1.0 - absf(wave - (0.5 + float(i) * 0.45)), 0.0, 1.0) if act else 0.0
		_bowers_bar(p, bx, 1.6, rh, GRAY.lerp(GOLD, gl))
	var r0: int = 1 if n < 21 else 2
	var r1: int = 1 if n < 20 else 2
	var d0: int = 3 if n < 21 else (4 if n < 201 else 5)
	var d1: int = 3 if n < 20 else (4 if n < 200 else 5)
	var lead_end: float = 41.4 + lerpf(float(l0), float(l1), ow) * 2.6
	var tail_start: float = orx - 1.4 - lerpf(float(r0), float(r1), ow) * 2.6
	var mid: float = (_bowers_orx(1) + 40.0) * 0.5 if n == 1 else (lead_end + tail_start) * 0.5
	var dc: float = lerpf(float(d0), float(d1), ow)
	for j: int in range(d1):
		var dx: float = mid + (float(j) - 0.5 * (dc - 1.0)) * 1.9
		if n > 1 or orx > dx + 2.0:
			var dp: float = clampf(1.0 - absf(wave - (1.8 + float(j) * 0.35)), 0.0, 1.0) if act else 0.0
			var dr: float = (0.55 + 0.35 * dp) * (ow if j >= d0 else 1.0)
			if dr > 0.05:
				p.dot(dx, 12.5, EDGE.lerp(WHITE, dp), dr)
	for j: int in range(r1):
		var tx: float = orx - 4.0 - float(j) * 2.6
		var th: float = 7.0 * (clampf((ow - 0.55) / 0.45, 0.0, 1.0) if n == 1 else (ow if j >= r0 else 1.0))
		var tgl: float = clampf(1.0 - absf(wave - (3.6 + float(r1 - 1 - j) * 0.45)), 0.0, 1.0) if act else 0.0
		_bowers_bar(p, tx, 1.6, th, GRAY.lerp(GOLD, tgl))


const FAST_GOODSTEIN_MS := 180.0


static func _fast_goodstein_slots(k: int) -> Array[int]:
	var hi: int = 0
	var v: int = k
	while v > 1:
		v >>= 1
		hi += 1
	var out: Array[int] = []
	if hi >= 10:
		out.append(hi)
		out.append(hi - 1)
		out.append(-1)
	for i: int in range(6 if hi >= 10 else hi, -1, -1):
		out.append(i)
	return out


static func _fast_goodstein_ctz(k: int) -> int:
	var b: int = 0
	var v: int = k
	while v > 0 and (v & 1) == 0:
		v >>= 1
		b += 1
	return b


static func _fast_goodstein_bar(p, x: float, e: int, sc: float, bump: float, ink: Color) -> void:
	var h: float = (3.2 + 11.2 * float(e) / float(e + 5) + bump * (0.5 + 2.8 * float(e) / float(e + 3))) * sc
	var col: Color = ink.lerp(WHITE, 0.25 * bump)
	p.box(x - 1.7, 21.5 - h, 3.4, h, col)
	var rem: int = e
	var bit: int = 0
	var tier: int = 0
	while rem > 0 and tier < 4:
		if (rem & 1) == 1:
			var pw: float = 1.6 + 0.42 * float(mini(bit, 4))
			p.box(x - 0.5 * pw, 21.2 - h - (1.2 + 0.4 * bump) * float(tier + 1) * sc, pw, 0.85 * sc, col.lerp(WHITE, 0.35))
			tier += 1
		rem >>= 1
		bit += 1


static func _fast_goodstein(p, n: int, phase: float, _machine: Dictionary) -> void:
	var k1: int = maxi(n, 0) + 1
	var k0: int = maxi(k1 - 1, 1)
	var t: float = 1.0 if n <= 0 else clampf(phase, 0.0, 1.0)
	var su: float = clampf((t - 0.15) / 0.77, 0.0, 1.0)
	var u: float = su * su * (3.0 - 2.0 * su)
	var bump: float = sin(clampf(t / 0.65, 0.0, 1.0) * PI)
	var s0: Array[int] = _fast_goodstein_slots(k0)
	var s1: Array[int] = _fast_goodstein_slots(k1)
	var c0: int = _fast_goodstein_ctz(k0)
	var c1: int = _fast_goodstein_ctz(k1)
	var pitch: float = 6.2 + 0.55 * bump
	var half: float = lerpf(0.5 * float(s0.size() - 1), 0.5 * float(s1.size() - 1), u) * pitch
	p.stroke(Vector2(33.6 - half, 21.5), Vector2(38.4 + half, 21.5), EDGE)
	var slots: Array[int] = []
	for e: int in s1:
		slots.append(e)
	for e: int in s0:
		if not slots.has(e):
			slots.append(e)
	for e: int in slots:
		var i0: int = s0.find(e)
		var i1: int = s1.find(e)
		var x0: float = 36.0 + (float(i0) - 0.5 * float(s0.size() - 1)) * pitch
		var x1: float = 36.0 + (float(i1) - 0.5 * float(s1.size() - 1)) * pitch
		var x: float = x1 if i0 < 0 else (x0 if i1 < 0 else lerpf(x0, x1, u))
		if e < 0:
			var a: float = lerpf(1.0 if i0 >= 0 else 0.0, 1.0 if i1 >= 0 else 0.0, u)
			if a > 0.05:
				var d_ink: Color = (GOLD if s0[0] >= 10 and c0 >= 7 and c0 <= s0[0] - 2 else EDGE).lerp(GOLD if s1[0] >= 10 and c1 >= 7 and c1 <= s1[0] - 2 else EDGE, u)
				for d: int in range(-1, 2):
					p.dot(x + float(d) * 1.4, 18.0 - 1.0 * bump, d_ink, 0.45 * a)
			continue
		var nh: float = 0.65 * lerpf(1.0 if i0 >= 0 else 0.0, 1.0 if i1 >= 0 else 0.0, u)
		if nh > 0.03:
			p.box(x - 0.6, 21.5 - nh, 1.2, nh, EDGE)
		var b0: bool = i0 >= 0 and ((k0 >> e) & 1) == 1
		var b1: bool = i1 >= 0 and ((k1 >> e) & 1) == 1
		var sc: float = lerpf(1.0 if b0 else 0.0, 1.0 if b1 else 0.0, u)
		if sc > 0.01:
			var col0: Color = GOLD if (b0 and e == c0) else (GRAY if b0 else GOLD)
			var col1: Color = GOLD if (b1 and e == c1) else (GRAY if b1 else EDGE)
			_fast_goodstein_bar(p, x, e, sc, bump, col0.lerp(col1, u))
	if t > 0.35 and t < 0.96:
		var dt: float = (t - 0.35) / 0.61
		var cw: float = lerpf(3.4, 1.4, dt)
		p.box(37.8 + half + 2.4 * dt - 0.5 * cw, 19.6 + 3.2 * dt * dt, cw, lerpf(1.5, 0.6, dt), GOLD.lerp(SHADE, dt))


const TREE_MS := 180.0


static func _tree(p, n: int, phase: float, _machine: Dictionary) -> void:
	if n <= 0:
		_tree_draw(p, 0, 12.0, 1.0, Vector2(12.0, 12.5), 0.0, 1.0)
		return
	var t: float = clampf(phase, 0.0, 1.0)
	var s_u: float = clampf(t / 0.55, 0.0, 1.0)
	var shift: float = 1.0 - (1.0 - s_u) * (1.0 - s_u) if n >= 4 else 0.0
	var prev_start: int = maxi(0, n - 4)
	for c in range(prev_start, n):
		var slot: int = c - prev_start
		if n >= 4 and slot == 0:
			var ex: float = clampf(t / 0.38, 0.0, 1.0)
			if ex < 0.99:
				var exit_x: float = 12.0 - 5.5 * (1.0 - (1.0 - ex) * (1.0 - ex))
				_tree_draw(p, c, exit_x, 1.0, Vector2(exit_x, 12.5), 3.0, 1.0 - ex)
		else:
			var cx: float = 12.0 + 16.0 * (float(slot) - shift)
			_tree_draw(p, c, cx, 1.0, Vector2(cx, 12.5), float(n - 1 - c) + t, 1.0)
	if t > 0.001:
		var prev_cx: float = 12.0 + 16.0 * (float(mini(n - 1, 3)) - shift)
		var prev_flip: float = -1.0 if (n - 1 >= 3 and (n - 4) % 12 >= 6) else 1.0
		var pr: Vector4 = _tree_shape(n - 1)[0]
		var target_cx: float = 12.0 + 16.0 * float(mini(n, 3))
		_tree_draw(p, n, target_cx, t, Vector2(prev_cx + pr.z * prev_flip, 12.5 + pr.w), 0.0, 1.0)


static func _tree_shape(c: int) -> Array[Vector4]:
	match c if c < 3 else 3 + (c - 3) % 6:
		0: return [Vector4(-1.0, 0.0, 0.0, 0.0)]
		1: return [Vector4(-1.0, 0.0, -2.8, -4.5), Vector4(0.0, 1.0, -2.8, 4.5), Vector4(-2.0, 2.0, 3.2, 0.0)]
		2: return [Vector4(-1.0, 0.0, 0.0, -5.0), Vector4(0.0, 1.0, -4.5, 4.5), Vector4(0.0, 1.0, 4.5, 4.5)]
		3: return [Vector4(-1.0, 0.0, 0.0, -5.0), Vector4(0.0, 1.0, -4.8, 4.5), Vector4(0.0, 1.0, 0.0, 5.0), Vector4(0.0, 1.0, 4.8, 4.5)]
		4: return [Vector4(-1.0, 0.0, -0.5, -5.5), Vector4(0.0, 1.0, -4.5, 1.5), Vector4(0.0, 1.0, 2.5, -0.5), Vector4(2.0, 2.0, 0.0, 5.5), Vector4(2.0, 2.0, 5.0, 5.5)]
		5: return [Vector4(-1.0, 0.0, 0.0, -5.5), Vector4(0.0, 1.0, 0.0, -0.5), Vector4(1.0, 2.0, -4.8, 5.5), Vector4(1.0, 2.0, 0.0, 5.5), Vector4(1.0, 2.0, 4.8, 5.5)]
		6: return [Vector4(-1.0, 0.0, 0.0, -5.5), Vector4(0.0, 1.0, -3.0, -0.5), Vector4(0.0, 1.0, 3.8, -0.5), Vector4(1.0, 2.0, -5.2, 5.5), Vector4(1.0, 2.0, -0.8, 5.5), Vector4(2.0, 2.0, 4.8, 5.5)]
		7: return [Vector4(-1.0, 0.0, -3.0, -5.5), Vector4(0.0, 1.0, 1.5, -1.0), Vector4(1.0, 2.0, -2.0, 5.0), Vector4(1.0, 2.0, 4.8, 5.0)]
		_: return [Vector4(-1.0, 0.0, 0.0, -5.5), Vector4(0.0, 1.0, -3.5, -0.5), Vector4(0.0, 1.0, 3.5, -0.5), Vector4(1.0, 2.0, -5.2, 5.5), Vector4(1.0, 2.0, -1.8, 5.5), Vector4(2.0, 2.0, 1.8, 5.5), Vector4(2.0, 2.0, 5.2, 5.5)]


static func _tree_draw(p, c: int, cx: float, grow: float, root_from: Vector2, age: float, alpha: float) -> void:
	var nodes: Array[Vector4] = _tree_shape(c)
	var flip: float = -1.0 if (c >= 3 and (c - 3) % 12 >= 6) else 1.0
	var has_d2: bool = nodes[nodes.size() - 1].y >= 2.0
	var n_ink: Color = Color(GOLD.lerp(WHITE, clampf(age, 0.0, 1.0)) if age <= 1.0 else (WHITE.lerp(GRAY, age - 1.0) if age <= 2.0 else GRAY.lerp(EDGE, clampf(age - 2.0, 0.0, 1.0))), alpha)
	var e_ink: Color = Color(EDGE.lerp(GOLD, 0.35 * (1.0 - clampf(age, 0.0, 1.0))) if age <= 1.0 else EDGE.lerp(SHADE, clampf((age - 1.0) * 0.5, 0.0, 1.0)), alpha)
	var root_u: float = clampf(grow / 0.30, 0.0, 1.0)
	var pts: Array[Vector2] = [root_from.lerp(Vector2(cx + nodes[0].z * flip, 12.5 + nodes[0].w), root_u * root_u * (3.0 - 2.0 * root_u))]
	var vis: Array[float] = [1.0 if grow >= 1.0 else clampf(grow / 0.14, 0.35, 1.0)]
	for i in range(1, nodes.size()):
		var node: Vector4 = nodes[i]
		var par: int = int(node.x)
		var orig: Vector2 = pts[0] if par < 0 else pts[par]
		var start_t: float = 0.56 if node.y >= 2.0 else 0.28
		var span_t: float = 0.42 if node.y >= 2.0 else (0.38 if has_d2 else 0.68)
		var u: float = 1.0 if grow >= 1.0 else clampf((grow - start_t) / span_t, 0.0, 1.0)
		var e: float = 1.0 - (1.0 - u) * (1.0 - u)
		pts.append(orig.lerp(Vector2(cx + node.z * flip, 12.5 + node.w), e))
		vis.append(e)
		if par >= 0 and e > 0.001:
			p.stroke(orig, pts[i], e_ink)
	for i in range(nodes.size()):
		if vis[i] > 0.001:
			p.dot(pts[i].x, pts[i].y, n_ink, 1.15 if grow >= 1.0 else 1.15 * clampf(vis[i] * 1.35, 0.35, 1.0))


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
