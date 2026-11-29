extends RefCounted

const Growth = preload("res://growth.gd")
const Early = preload("res://early_patterns.gd")
const LateSequences = preload("res://late_sequences.gd")
const Late = preload("res://late_power_motion.gd")
const GOLD := Color("#d9c58b")
const WHITE := Color("#e9e6dd")
const GRAY := Color("#8a8678")
const EDGE := Color("#625744")
const SHADE := Color("#383125")
const GRID := Vector2(72, 25)


class Diagram:
	var canvas: Control
	var unit: float
	var origin: Vector2
	var bounds: Rect2
	var fade: float

	func _init(surface: Control, area: Rect2) -> void:
		canvas = surface
		bounds = area
		fade = minf(2.0 * minf(area.size.x / GRID.x, area.size.y / GRID.y), area.size.y * 0.25)
		unit = minf(bounds.size.x / GRID.x, bounds.size.y / GRID.y)
		origin = bounds.get_center() - GRID * unit * 0.5

	# Nothing is cut by a hard line at the top or bottom: ink fades out over `fade` pixels toward both
	# edges of the area. Every stage that draws through box/stroke/line/shade gets this.
	func edge_alpha(y: float) -> float:
		return clampf(minf(y - bounds.position.y, bounds.end.y - y) / maxf(fade, 0.001), 0.0, 1.0)

	func _tint(ink: Color, y: float) -> Color:
		return Color(ink, ink.a * edge_alpha(y))

	func box(x: float, y: float, w: float, h: float, ink: Color) -> void:
		shade(Rect2(origin + Vector2(x, y) * unit, Vector2(w, h) * unit), ink)

	# Rect in canvas pixels, clipped to the area sideways and faded at its top and bottom.
	func shade(rect: Rect2, ink: Color) -> void:
		var r := bounds.intersection(rect)
		if not r.has_area():
			return
		Early.fade_rect(canvas, r, ink, bounds.position.y, bounds.end.y, fade)

	# Line in canvas pixels: clipped to the area (Liang-Barsky) and faded at the top and bottom.
	func line(a: Vector2, b: Vector2, ink: Color, width: float) -> void:
		var d := b - a
		var t0 := 0.0
		var t1 := 1.0
		var dps := [-d.x, d.x, -d.y, d.y]
		var dqs := [a.x - bounds.position.x, bounds.end.x - a.x, a.y - bounds.position.y, bounds.end.y - a.y]
		for side in range(4):
			var dp: float = dps[side]
			var dq: float = dqs[side]
			if is_zero_approx(dp):
				if dq < 0.0:
					return
			elif dp < 0.0:
				t0 = maxf(t0, dq / dp)
			else:
				t1 = minf(t1, dq / dp)
		if t0 >= t1:
			return
		var ts := [t0, t1]
		if not is_zero_approx(d.y):
			for edge in [bounds.position.y + fade, bounds.end.y - fade]:
				var t: float = (edge - a.y) / d.y
				if t > t0 and t < t1:
					ts.append(t)
		ts.sort()
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		for t in ts:
			var at: Vector2 = a + d * t
			points.append(at)
			colors.append(_tint(ink, at.y))
		canvas.draw_polyline_colors(points, colors, width, true)

	func disc(at: Vector2, radius: float, ink: Color) -> void:
		canvas.draw_circle(at, radius, _tint(ink, at.y), true, -1.0, true)

	func stroke(a: Vector2, b: Vector2, ink: Color = EDGE) -> void:
		line(origin + a * unit, origin + b * unit, ink, maxf(0.8, unit * 0.62))

	func frame(x: float, y: float, w: float, h: float, ink: Color = EDGE) -> void:
		box(x, y, w, 0.8, ink)
		box(x, y + h - 0.8, w, 0.8, ink)
		box(x, y + 0.8, 0.8, h - 1.6, ink)
		box(x + w - 0.8, y + 0.8, 0.8, h - 1.6, ink)

	func arrow(x: float, y: float, width: float, ink: Color = GOLD) -> void:
		var tip := Vector2(x + width, y)
		stroke(Vector2(x, y), tip, ink)
		stroke(tip - Vector2(2, 1.5), tip, ink)
		stroke(tip - Vector2(2, -1.5), tip, ink)

	func arrows_up(x: float, y: float, rank: int, ink: Color) -> void:
		for i in range(rank):
			var tip := Vector2(x + i * 4 + 1, y)
			stroke(tip + Vector2(0, 4.5), tip, ink)
			stroke(tip + Vector2(-1.25, 1.5), tip, ink)
			stroke(tip + Vector2(1.25, 1.5), tip, ink)

	func dot(x: float, y: float, ink: Color = GOLD, size: float = 1.2) -> void:
		var radius := maxf(0.45, unit * size)
		var margin := Vector2.ONE * (radius + 0.5)
		var at := (origin + Vector2(x, y) * unit).clamp(bounds.position + margin, bounds.end - margin)
		canvas.draw_circle(at, radius, _tint(ink, at.y), true, -1, true)


static func draw(canvas: Control, key: String, step: int, phase: float, area: Rect2) -> void:
	if area.size.x < 30 or area.size.y < 12:
		return
	var p := Diagram.new(canvas, area)
	var n := maxi(step, 0)
	var ease := clampf(phase, 0, 1)
	match key:
		"fib":
			_fibonacci(p, n, ease)
		"double":
			_double(p, n, ease)
		"pi_digits":
			_pi(p, n, ease)
		"factorial":
			_insert(p, n, ease)
		"graphs":
			_graph_choices(p, n, ease)
		"square", "growing_power", "tower", "tower_double", "tower_in_tower", \
		"triple", "quadruple", "quintuple", "sextuple", "variable_arrows":
			Late.draw(p, key, n, ease)
		"graham", "conway", "bowers", "fast_goodstein", "tree", "sscg", "busy_beaver", "beeping_beaver", "oracle_beaver", "rayo":
			LateSequences.draw(p, key, n, ease, {})
		_:
			return


# Older material fades from gold through gray to edge.
static func _age_ink(age: float) -> Color:
	if age <= 0.0:
		return GOLD
	if age < 4.0:
		return GOLD.lerp(GRAY, age / 4.0)
	return GRAY.lerp(EDGE, minf((age - 4.0) / 8.0, 1.0))


static func _fill(p: Diagram, r: Rect2, ink: Color) -> void:
	p.shade(r, ink)


static func _seg(p: Diagram, a: Vector2, b: Vector2, ink: Color, width: float) -> void:
	p.line(a, b, ink, width)


# Fibonacci: a golden spiral of squares. Each tap glues a square (side = sum of the
# last two) onto the long side, and the camera zooms out by phi while turning 90
# degrees, so the newest square always lands on the same side of the screen.
static func _fibonacci(p: Diagram, n: int, e: float) -> void:
	var m := n + 2
	var q := PackedFloat64Array() # q[k] = F(k-1) / F(k)
	q.resize(64)
	var f0 := 0.0
	var f1 := 1.0
	for k in range(2, 64):
		var f2 := f0 + f1
		q[k] = f1 / f2
		f0 = f1
		f1 = f2
	var qm := q[mini(m, 63)]
	var portrait := p.bounds.size.x < p.bounds.size.y
	var theta := (PI * 0.5 if portrait else 0.0) - PI * 0.5 * (1.0 - e)
	var length := qm + e
	var bw := length * absf(cos(theta)) + absf(sin(theta))
	var bh := length * absf(sin(theta)) + absf(cos(theta))
	var scale := minf(0.92 * p.bounds.size.x / bw, 0.92 * p.bounds.size.y / bh)
	var centre := p.bounds.get_center()
	var mid := Vector2(length * 0.5, 0.5)
	var origin := Vector2.ZERO
	var u := Vector2.RIGHT
	var v := Vector2.DOWN
	var s := 1.0
	for k in range(m, 0, -1):
		if s * scale < 0.6:
			break
		var qk := q[mini(k, 63)]
		var ctr := origin + u * (s * qk)
		var grow := e if k == m else 1.0
		var age := float(m - k) - 1.0 + e
		var inset := 1.2 / scale if s * scale > 5.0 else 0.0
		var w := s * grow
		if w > 2.0 * inset:
			var corners := PackedVector2Array()
			for c in [Vector2(inset, inset), Vector2(w - inset, inset), Vector2(w - inset, s - inset), Vector2(inset, s - inset)]:
				var at: Vector2 = ctr + u * c.x + v * c.y
				corners.append(centre + (at - mid).rotated(theta) * scale)
			p.canvas.draw_colored_polygon(corners, _age_ink(age).lerp(SHADE, 0.6))
		var arc := PackedVector2Array()
		var steps := clampi(int(s * scale * 0.4), 4, 18)
		var end_angle := acos(clampf(grow, 0.0, 1.0))
		for i in range(steps + 1):
			var angle := lerpf(PI * 0.5, end_angle, float(i) / steps)
			var at := ctr + (u * cos(angle) + v * sin(angle)) * s
			arc.append(centre + (at - mid).rotated(theta) * scale)
		p.canvas.draw_polyline(arc, _age_ink(age), 1.4 + (1.6 if age < 1.0 else 0.0), true)
		origin = ctr
		var turned := v
		v = -u
		u = turned
		s *= qk


# Doubling: the whole is two copies of the previous whole, split alternately sideways
# and downward. The view keeps the whole filling the area, so each tap the old whole
# shrinks into one half and a gold copy slides in beside it. Only the newest levels of
# the split tree are drawn as cells; cell colour is the tap that created it.
const DOUBLE_DEPTH := 6

static func _double(p: Diagram, n: int, e: float) -> void:
	var area := p.bounds
	if n == 0:
		var seed_px := clampf(minf(area.size.x, area.size.y) / 6.0, 8.0, 36.0)
		_fill(p, Rect2(area.get_center() - Vector2.ONE * seed_px * 0.5, Vector2.ONE * seed_px), GOLD)
		return
	var sideways := n % 2 == 1
	var old := Vector2(2.0 if (n - 1) % 2 == 1 else 1.0, 1.0)
	var extent := Vector2(old.x * (1.0 + e), old.y) if sideways else Vector2(old.x, old.y * (1.0 + e))
	var f := minf(0.94 * area.size.x / extent.x, 0.94 * area.size.y / extent.y)
	var top_left := area.get_center() - extent * f * 0.5
	var size := old * f
	var shift := (Vector2(old.x, 0.0) if sideways else Vector2(0.0, old.y)) * f * e
	_double_node(p, Rect2(top_left, size), n - 1, 0, -1, -1, e, 1.0)
	_double_node(p, Rect2(top_left + shift, size), n - 1, 0, 0, -1, 0.0, e)


# r1 and r2: depths of the first two right (copy) turns on the way down, or -1.
static func _double_node(p: Diagram, r: Rect2, k: int, d: int, r1: int, r2: int, shift: float, alpha: float) -> void:
	if k == 0 or d >= DOUBLE_DEPTH or minf(r.size.x, r.size.y) < 3.0:
		var a1 := float(r1 if r1 >= 0 else DOUBLE_DEPTH) + shift
		var a2 := float(r2 if r2 >= 0 else DOUBLE_DEPTH) + shift
		var ink := _age_ink(a1).lerp(_age_ink(a2), 0.5)
		ink.a = alpha
		var inset := 1.0 if minf(r.size.x, r.size.y) >= 5.0 else 0.0
		_fill(p, r.grow(-inset), ink)
		return
	var half := Vector2(r.size.x * 0.5, r.size.y) if k % 2 == 1 else Vector2(r.size.x, r.size.y * 0.5)
	var step := Vector2(half.x, 0.0) if k % 2 == 1 else Vector2(0.0, half.y)
	_double_node(p, Rect2(r.position, half), k - 1, d + 1, r1, r2, shift, alpha)
	var a := d if r1 < 0 else r1
	var b := r2 if r1 < 0 else (d if r2 < 0 else r2)
	_double_node(p, Rect2(r.position + step, half), k - 1, d + 1, a, b, shift, alpha)


# π digits: a decimal microscope. Every tap zooms 10x into the cell holding π: that
# cell widens to fill the next ruler, so each ruler is one more digit of precision.
# The newest digits are read out below, newest in gold, older ones fading.
const PI_ROWS := 5
const PI_READOUT := 60

static func _pi(p: Diagram, n: int, e: float) -> void:
	var digits := Growth.PI_DIGITS
	var known := digits.length()
	var cv := p.canvas
	var area := p.bounds
	var font := ThemeDB.fallback_font
	var fs := 14
	var adv := maxf(font.get_string_size("0", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, 1.0)
	var line_h := float(fs) + 4.0
	var w := area.size.x - 12.0
	var per_row := maxi(int(w / adv), 4)
	var shown := mini(n, PI_READOUT)
	var text_rows := ceili(float(shown + 2) / per_row)
	var text_h := text_rows * line_h + 4.0
	# Rulers: the last PI_ROWS levels, newest at the bottom.
	var rows := mini(n, PI_ROWS)
	var ruler_h := maxf(area.size.y - text_h - 8.0, 20.0)
	var pitch := ruler_h / PI_ROWS
	var bar := clampf(pitch * 0.4, 6.0, 24.0)
	var x0 := area.position.x + 6.0
	var first := maxi(n - PI_ROWS - 1, 0)
	for k in range(first, n):
		var slot := float(k)
		if n > PI_ROWS:
			slot = float(k - (n - PI_ROWS)) + (1.0 - e)
		var y := area.position.y + 6.0 + (slot + 0.5) * pitch - bar * 0.5
		var age := float(n - 1 - k) + (e if k < n - 1 else 0.0)
		var alpha := 1.0
		if k == n - 1:
			alpha = e
		elif slot < 0.0:
			alpha = 1.0 - e if n > PI_ROWS else 0.0
		var ink := _age_ink(age)
		ink.a = alpha
		var hit := int(digits[(k + 1) % known])
		var cw := w / 10.0
		# wedge from the cell above into this full-width ruler
		if k > first:
			var up := int(digits[k % known])
			var top_y := y - pitch + bar
			var l := lerpf(x0 + up * cw, x0, e if k == n - 1 else 1.0)
			var r := lerpf(x0 + (up + 1) * cw, x0 + w, e if k == n - 1 else 1.0)
			var fading := 1.0 - e if (k - 1 == first and n > PI_ROWS) else 1.0
			var wedge := Color(GRAY, 0.35 * minf(alpha, fading))
			cv.draw_line(Vector2(x0 + up * cw, top_y), Vector2(l, y), wedge, 1.0, true)
			cv.draw_line(Vector2(x0 + (up + 1) * cw, top_y), Vector2(r, y), wedge, 1.0, true)
		cv.draw_rect(Rect2(x0 + hit * cw, y, cw, bar), Color(GOLD if k == n - 1 else ink, 0.55 * alpha))
		for c in range(11):
			cv.draw_line(Vector2(x0 + c * cw, y), Vector2(x0 + c * cw, y + bar), Color(ink, 0.8 * alpha), 1.0)
		cv.draw_line(Vector2(x0, y + bar), Vector2(x0 + w, y + bar), Color(ink, 0.8 * alpha), 1.0)
		if cw >= 14.0 and k == n - 1:
			for c in range(10):
				var lab := font.get_string_size(str(c), HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
				cv.draw_string(font, Vector2(x0 + (c + 0.5) * cw - lab * 0.5, y + bar * 0.5 + 4.0), str(c), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(WHITE if c == hit else GRAY, alpha))
	# Readout: "3." then the last digits, wrapped; older digits fade.
	var text := "3." if n <= PI_READOUT else "…"
	var chars := PackedStringArray()
	for ch in text:
		chars.append(ch)
	for i in range(n - shown + 1, n + 1):
		chars.append(digits[i % known])
	var ty := area.end.y - text_h + line_h - 4.0
	for i in range(chars.size()):
		var last := i == chars.size() - 1
		var ink2 := Color(GOLD, e) if last else _age_ink(maxf(float(chars.size() - 1 - i), 1.0))
		cv.draw_string(font, Vector2(x0 + (i % per_row) * adv, ty + (i / per_row) * line_h), chars[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink2)


# Factorial: a nested fan. The newest object can go in any of its slots, so the top
# fan has one spoke per slot; each spoke ends in a small copy of the previous whole.
# A tap makes the old whole one spoke-tip of a new, larger fan and grows copies at
# the other tips.
static func _insert(p: Diagram, n: int, e: float) -> void:
	var c := p.bounds.get_center()
	var radius := 0.46 * minf(p.bounds.size.x, p.bounds.size.y)
	var m := n + 2
	var cnt := mini(m, 40)
	var s := minf(0.34, 3.0 / cnt)
	var batch := FanBatch.new(p)
	# Old whole: its centre moves out along spoke 0 while it shrinks to tip size.
	_fan(batch, c + _spoke(0, cnt) * radius * e, radius * lerpf(1.0, s, e), m - 1, 1, e, 1.0)
	# Every other tip carries the same small copy: build it once, stamp it at each tip.
	var copy := FanBatch.new(p)
	copy.cull = false
	if e > 0.0:
		_fan(copy, Vector2.ZERO, radius * s * e, m - 1, 1, 0.0, e)
	for i in range(cnt):
		var tip := c + _spoke(i, cnt) * radius * e
		_seg(p, c, tip, _age_ink(0.0), 2.0)
		if i > 0:
			batch.stamp(copy, tip)
	batch.flush()
	p.disc(c, 3.0, GOLD)


static func _spoke(i: int, cnt: int) -> Vector2:
	return Vector2.from_angle(TAU * i / cnt - PI * 0.5)


# Collects the small spokes and leaf dots of the fans as line segments and draws them with one multiline call per width
# (was one draw call per piece, ~9000 per tap). Each piece fades by the area edge at its midpoint; pieces outside are dropped.
class FanBatch:
	var p: Diagram
	var slot_of := {} # width -> index
	var pts: Array[PackedVector2Array] = []
	var cols: Array[PackedColorArray] = []
	var widths := PackedFloat32Array()
	var cull := true # off for a copy built around the origin and stamped elsewhere

	func _init(diagram: Diagram) -> void:
		p = diagram

	func _slot(width: float) -> int:
		if not slot_of.has(width):
			slot_of[width] = pts.size()
			pts.append(PackedVector2Array())
			cols.append(PackedColorArray())
			widths.append(width)
		return slot_of[width]

	func add(a: Vector2, b: Vector2, ink: Color, width: float) -> void:
		var k := _slot(width)
		pts[k].append(a)
		pts[k].append(b)
		cols[k].append(ink)

	func stamp(other: FanBatch, offset: Vector2) -> void:
		for w in other.widths.size():
			var k := _slot(other.widths[w])
			var src := other.pts[w]
			for j in range(0, src.size(), 2):
				pts[k].append(src[j] + offset)
				pts[k].append(src[j + 1] + offset)
			cols[k].append_array(other.cols[w])

	func flush() -> void:
		for k in pts.size():
			var src := pts[k]
			var out_pts := PackedVector2Array()
			var out_cols := PackedColorArray()
			for j in range(0, src.size(), 2):
				var mid := (src[j] + src[j + 1]) * 0.5
				if not p.bounds.has_point(mid):
					continue
				out_pts.append(src[j])
				out_pts.append(src[j + 1])
				var ink := cols[k][int(j / 2)]
				out_cols.append(Color(ink, ink.a * p.edge_alpha(mid.y)))
			if not out_cols.is_empty():
				p.canvas.draw_multiline_colors(out_pts, out_cols, widths[k], true)


static func p_bounds_near(batch: FanBatch, c: Vector2, radius: float) -> bool:
	return batch.p.bounds.grow(radius).has_point(c)


# A fan of m spokes around c with spoke length radius; each tip carries a fan of m-1.
static func _fan(batch: FanBatch, c: Vector2, radius: float, m: int, depth: int, shift: float, alpha: float) -> void:
	if m <= 1 or radius < 2.5:
		var dot := _age_ink(depth + shift)
		dot.a = alpha
		# A square dot: a flat-capped stub as long as it is wide.
		var w := 2.0 * clampf(radius * 0.5, 1.0, 3.0)
		batch.add(c - Vector2(w * 0.5, 0), c + Vector2(w * 0.5, 0), dot, w)
		return
	var cnt := mini(m, 12)
	var s := minf(0.34, 3.0 / cnt)
	var ink := _age_ink(float(depth - 1) + shift)
	ink.a = alpha
	for i in range(cnt):
		var tip := c + _spoke(i, cnt) * radius
		batch.add(c, tip, ink, maxf(0.8, 1.6 - 0.3 * depth))
		if not batch.cull or p_bounds_near(batch, tip, radius):
			_fan(batch, tip, radius * s, m - 1, depth + 1, shift, alpha)


# Graphs: every point sits on a ring and every chosen edge is a chord, so the whole graph is readable at once. A tap adds
# one point; its v-1 candidate edges sweep around the ring in turn, each either growing into a gold edge or flashing
# and vanishing (the independent yes/no that doubles the count). Older edges cool from gold to gray by generation.
# Past GRAPH_RING points the ring keeps the newest ones and the rest sink into a dim cloud at the centre; the newest
# point still reaches into the cloud with a sample of its edges.
const GRAPH_RING := 28
const GRAPH_CLOUD := 150
const GRAPH_CLOUD_LINES := 24

static func _graph_choices(p: Diagram, n: int, e: float) -> void:
	var v := n + 2
	var c := p.bounds.get_center()
	var radius := 0.44 * minf(p.bounds.size.x, p.bounds.size.y)
	var ring := mini(v, GRAPH_RING)
	var first := v - ring # oldest point still on the ring
	var dot := clampf(radius * TAU / ring * 0.28, 1.6, 5.0)
	# Cloud spacing eases from last tap's value to this one's, so cloud points do not jump.
	var cloud_step := 0.3 * radius * lerpf(1.0 / sqrt(maxf(first - 1, 1.0)), 1.0 / sqrt(maxf(first, 1.0)), e)
	var batch := FanBatch.new(p)
	# Position of point j; its ring slot slides one place per tap, and the oldest slides into the cloud.
	var place := func(j: int) -> Vector2:
		var frac: float
		if v <= GRAPH_RING:
			frac = j * lerpf(1.0 / (v - 1), 1.0 / v, e)
		else:
			frac = (j - (v - 1) + ring - 1 + (1.0 - e)) / ring
		var on_ring := c + Vector2.from_angle(-PI * 0.5 + TAU * frac) * radius
		if j >= first:
			return on_ring
		var rest := c + Vector2.from_angle(j * 2.39996) * cloud_step * sqrt(j + 1.0)
		return on_ring.lerp(rest, clampf(e + (first - 1 - j), 0.0, 1.0)) if j == first - 1 else rest
	var spot := {}
	for j in range(first, v):
		spot[j] = place.call(j)
	var newest: Vector2 = spot[v - 1]
	var thin := clampf(8.0 / sqrt(float(ring)), 0.35, 1.0)
	for x in range(first, v - 1):
		for y in range(x + 1, v - 1):
			if _edge_on(x, y, 0):
				var ink := _age_ink(float(v - 2 - y) - 1.0 + e)
				ink.a = thin
				batch.add(spot[x], spot[y], ink, 0.9)
	# The point sliding into the cloud keeps its chords while it goes, fading out over the tap.
	if first > 0:
		var sinking: Vector2 = place.call(first - 1)
		for y in range(first, v - 1):
			if _edge_on(first - 1, y, 0):
				batch.add(sinking, spot[y], Color(_age_ink(float(v - 2 - y) - 1.0 + e), thin * (1.0 - e)), 0.9)
	# The newest point's candidates sweep round the ring, oldest neighbour first.
	for j in range(first, v - 1):
		var reveal := clampf(e * 1.7 - 0.7 * float(j - first) / maxi(ring - 1, 1), 0.0, 1.0)
		var on := _edge_on(j, v - 1, 0)
		var tip: Vector2 = newest.lerp(spot[j], reveal)
		var ink := GOLD if on else Color(GRAY, 0.5 * (1.0 - reveal))
		if on or reveal < 1.0:
			batch.add(newest, tip, ink, 1.6 if on else 0.8)
	# Reach into the cloud: a sample of the newest point's edges to the points that have sunk into it.
	if first > 0:
		var lo := maxi(0, first - GRAPH_CLOUD)
		var stride := maxi(1, int((first - lo) / GRAPH_CLOUD_LINES))
		for j in range(lo, first, stride):
			if _edge_on(j, v - 1, 0):
				batch.add(newest, newest.lerp(place.call(j), e), Color(GOLD, 0.45), 0.8)
		for j in range(lo, first):
			var at: Vector2 = place.call(j)
			batch.add(at - Vector2(1.0, 0), at + Vector2(1.0, 0), Color(EDGE, 0.7), 2.0)
	batch.flush()
	for j in range(first, v):
		var ink := GOLD if j == v - 1 else _age_ink(float(v - 1 - j) - 1.0 + e)
		p.disc(spot[j], dot * (e if j == v - 1 else 1.0), ink)


static func _edge_on(i: int, j: int, variant: int) -> bool:
	var h := ((i + 1) * 73856093) ^ ((j + 1) * 19349663) ^ ((variant + 1) * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	return (h >> 16) & 1 == 1
