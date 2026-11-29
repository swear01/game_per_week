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

