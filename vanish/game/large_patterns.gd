extends RefCounted

const Growth = preload("res://growth.gd")
const LateSequences = preload("res://late_sequences.gd")
const Late = preload("res://late_power_motion.gd")
const GOLD := Color("#d9c58b")
const WHITE := Color("#e9e6dd")
const GRAY := Color("#8a8678")
const EDGE := Color("#625744")
const SHADE := Color("#383125")
const GRID := Vector2(72, 25)
const BB4 := ["1RB", "1LB", "1LA", "0LC", "1RZ", "1LD", "1RD", "0RA"]


class Diagram:
	var canvas: Control
	var unit: float
	var origin: Vector2
	var bounds: Rect2

	func _init(surface: Control, area: Rect2) -> void:
		canvas = surface
		bounds = area
		unit = minf(bounds.size.x / GRID.x, bounds.size.y / GRID.y)
		origin = bounds.get_center() - GRID * unit * 0.5

	func box(x: float, y: float, w: float, h: float, ink: Color) -> void:
		var rect := Rect2(origin + Vector2(x, y) * unit, Vector2(w, h) * unit)
		var visible := bounds.intersection(rect)
		if visible.has_area():
			canvas.draw_rect(visible, ink)

	func stroke(a: Vector2, b: Vector2, ink: Color = EDGE) -> void:
		var width := maxf(0.8, unit * 0.62)
		var margin := Vector2.ONE * (width * 0.5 + 0.5)
		canvas.draw_line(
			(origin + a * unit).clamp(bounds.position + margin, bounds.end - margin),
			(origin + b * unit).clamp(bounds.position + margin, bounds.end - margin),
			ink, width, true,
		)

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
		canvas.draw_circle(at, radius, ink, true, -1, true)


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
			var machine := _busy_tape(n) if key == "busy_beaver" and n <= 107 else {}
			LateSequences.draw(p, key, n, ease, machine)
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
	var visible := p.bounds.intersection(r)
	if visible.has_area():
		p.canvas.draw_rect(visible, ink)


# Line clipped to the diagram area (Liang-Barsky).
static func _seg(p: Diagram, a: Vector2, b: Vector2, ink: Color, width: float) -> void:
	var r := p.bounds
	var d := b - a
	var t0 := 0.0
	var t1 := 1.0
	for side in range(4):
		var dp: float = [-d.x, d.x, -d.y, d.y][side]
		var dq: float = [a.x - r.position.x, r.end.x - a.x, a.y - r.position.y, r.end.y - a.y][side]
		if is_zero_approx(dp):
			if dq < 0.0:
				return
		elif dp < 0.0:
			t0 = maxf(t0, dq / dp)
		else:
			t1 = minf(t1, dq / dp)
	if t0 < t1:
		p.canvas.draw_line(a + d * t0, a + d * t1, ink, width, true)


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


# Doubling: a grid of 2^n cells made by copying the whole and sliding the copy
# beside the original, alternately sideways and downward. Cell colour is the tap
# that created it.
static func _double(p: Diagram, n: int, e: float) -> void:
	var m := mini(n, 56 + (n & 1))
	var area := p.bounds
	if m == 0:
		var seed_px := clampf(minf(area.size.x, area.size.y) / 6.0, 8.0, 36.0)
		_fill(p, Rect2(area.get_center() - Vector2.ONE * seed_px * 0.5, Vector2.ONE * seed_px), GOLD)
		return
	var cols := pow(2.0, ceili((m - 1) / 2.0))
	var rows := pow(2.0, floori((m - 1) / 2.0))
	var sideways := m % 2 == 1
	var extent := Vector2(cols * (1.0 + e), rows) if sideways else Vector2(cols, rows * (1.0 + e))
	var b := clampf(minf(0.94 * area.size.x / extent.x, 0.94 * area.size.y / extent.y), 4.0, clampf(area.size.y * 0.3, 10.0, 36.0))
	var top_left := area.get_center() - extent * b * 0.5
	var shift := Vector2(cols, 0.0) * e if sideways else Vector2(0.0, rows) * e
	for copy in range(2):
		var offset := shift * copy
		for j in range(m):
			var band := _double_band(j)
			var ink := _age_ink(float(m - 1 - j) + e)
			if copy == 1:
				ink = ink.lerp(GOLD, e)
			_fill(p, Rect2(top_left + (band.position + offset) * b, band.size * b), ink)
		if b >= 5.0:
			_double_lines(p, top_left + offset * b, Vector2(cols, rows), b, clampf((b - 4.0) / 4.0, 0.0, 1.0) * 0.5)


# Rest-state region, in cells, of the cells created by tap j (j = 0 is the seed).
static func _double_band(j: int) -> Rect2:
	if j == 0:
		return Rect2(0, 0, 1, 1)
	var cols := pow(2.0, ceili((j - 1) / 2.0))
	var rows := pow(2.0, floori((j - 1) / 2.0))
	if j % 2 == 1:
		return Rect2(cols, 0, cols, rows)
	return Rect2(0, rows, cols, rows)


static func _double_lines(p: Diagram, at: Vector2, size: Vector2, b: float, alpha: float) -> void:
	var r := p.bounds
	var lines := PackedVector2Array()
	var y0 := maxf(at.y, r.position.y)
	var y1 := minf(at.y + size.y * b, r.end.y)
	var x0 := maxf(at.x, r.position.x)
	var x1 := minf(at.x + size.x * b, r.end.x)
	if y1 <= y0 or x1 <= x0:
		return
	for i in range(maxi(0, floori((r.position.x - at.x) / b)), mini(int(size.x), ceili((r.end.x - at.x) / b)) + 1):
		lines.append(Vector2(at.x + i * b, y0))
		lines.append(Vector2(at.x + i * b, y1))
	for i in range(maxi(0, floori((r.position.y - at.y) / b)), mini(int(size.y), ceili((r.end.y - at.y) / b)) + 1):
		lines.append(Vector2(x0, at.y + i * b))
		lines.append(Vector2(x1, at.y + i * b))
	if lines.size() > 1:
		p.canvas.draw_multiline(lines, Color(0, 0, 0, alpha), 1.0)


# π digits: every digit is a unit step in direction digit * 36 degrees. The walk
# keeps all earlier digits, and the camera pulls back as it wanders.
static func _pi(p: Diagram, n: int, e: float) -> void:
	var digits := Growth.PI_DIGITS
	var known := digits.length()
	var steps := mini(n, 4000)
	var pts := PackedVector2Array([Vector2.ZERO])
	var at := Vector2.ZERO
	for i in range(1, steps + 1):
		at += Vector2.from_angle(int(digits[i % known]) * TAU / 10.0)
		pts.append(at)
	var animating := steps > 0 and n <= 4000
	if animating:
		pts[steps] = pts[steps - 1].lerp(pts[steps], e)
	var lo := pts[0]
	var hi := pts[0]
	for pt in pts:
		lo = lo.min(pt)
		hi = hi.max(pt)
	var area := p.bounds
	var span := (hi - lo).max(Vector2.ONE * 0.001)
	var step_px := minf(clampf(minf(area.size.x, area.size.y) / 4.0, 10.0, 40.0), minf(0.9 * area.size.x / span.x, 0.9 * area.size.y / span.y))
	var mid := (lo + hi) * 0.5
	var screen := PackedVector2Array()
	var inks := PackedColorArray()
	for j in range(pts.size()):
		screen.append(area.get_center() + (pts[j] - mid) * step_px)
		inks.append(_age_ink(float(steps - j) - 1.0 + e))
	if screen.size() > 1:
		p.canvas.draw_polyline_colors(screen, inks, 1.6, true)
		p.canvas.draw_line(screen[screen.size() - 2], screen[screen.size() - 1], GOLD, 3.0, true)
	p.canvas.draw_circle(screen[0], 2.0, EDGE, true, -1.0, true)
	var head := screen[screen.size() - 1]
	if e < 1.0 and animating:
		p.canvas.draw_arc(head, 4.0 + 14.0 * e, 0.0, TAU, 24, Color(GOLD, 1.0 - e), 1.5, true)
	p.canvas.draw_circle(head, 3.6, GOLD, true, -1.0, true)


# Factorial: every permutation is a card (one cell per object, newest object gold).
# A tap inserts the new object into each slot of each old permutation, so every card
# fans out into a stack of cards with the gold cell stepping across.
static func _insert(p: Diagram, n: int, e: float) -> void:
	PermGrid.new(p, n + 2, e).draw()


class PermGrid:
	const LEVELS := 4
	var p: Diagram
	var objects: int
	var levels: int
	var e: float
	var cell: float
	var wide := PackedFloat64Array()
	var tall := PackedFloat64Array()
	var digit: Array[int] = [0, 0, 0, 0]

	func _init(diagram: Diagram, count: int, ease: float) -> void:
		p = diagram
		objects = count
		e = ease
		levels = mini(count - 1, LEVELS)
		wide.resize(levels)
		tall.resize(levels)
		wide[0] = objects - 1 + e
		tall[0] = 1.0 + (objects - 1) * e * (1.0 + _gap(0))
		for i in range(1, levels):
			var slots := objects - i
			if i % 2 == 1:
				wide[i] = slots * wide[i - 1] + (slots - 1) * _gap(i)
				tall[i] = tall[i - 1]
			else:
				tall[i] = slots * tall[i - 1] + (slots - 1) * _gap(i)
				wide[i] = wide[i - 1]

	func _gap(i: int) -> float:
		return 0.3 + 0.55 * i

	func _ink(age: float) -> Color:
		if age <= 0.0:
			return GOLD
		if age < 4.0:
			return GOLD.lerp(GRAY, age / 4.0)
		return GRAY.lerp(EDGE, minf((age - 4.0) / 8.0, 1.0))

	func draw() -> void:
		var area := p.bounds
		var top := levels - 1
		var fit := minf(0.94 * area.size.x / wide[top], 0.94 * area.size.y / tall[top])
		var top_size := clampf(minf(area.size.x, area.size.y) / 9.0, 6.0, 34.0)
		cell = maxf(minf(clampf(fit, 3.0, top_size), 0.9 * area.size.x / objects), 0.6)
		_block(top, area.get_center() - Vector2(wide[top], tall[top]) * cell * 0.5)

	func _block(level: int, at: Vector2) -> void:
		if level < 0:
			_card(at)
			return
		var slots := objects - level
		var sideways := level % 2 == 1
		var child := Vector2(wide[level - 1] if level > 0 else objects - 1 + e, tall[level - 1] if level > 0 else 1.0) * cell
		var gap := _gap(level) * cell
		var pitch := (child.x + gap) if sideways else (child.y + gap)
		if level == 0:
			pitch *= e
		var lo := (p.bounds.position.x - at.x) if sideways else (p.bounds.position.y - at.y)
		var hi := (p.bounds.end.x - at.x) if sideways else (p.bounds.end.y - at.y)
		var reach := child.x if sideways else child.y
		var first := 0
		var last := slots - 1
		if pitch < 0.05:
			last = 0 # copies still overlap: one card stands for all of them
		else:
			first = clampi(floori((lo - reach) / pitch), 0, slots - 1)
			last = clampi(ceili(hi / pitch), 0, slots - 1)
		for t in range(first, last + 1):
			digit[level] = t
			_block(level - 1, at + (Vector2(pitch * t, 0.0) if sideways else Vector2(0.0, pitch * t)))

	func _card(at: Vector2) -> void:
		# Where each varying object ends up in the card (index 0 is the newest).
		var spot: Array[int] = []
		spot.resize(levels)
		for i in range(levels - 1, -1, -1):
			for k in range(i + 1, levels):
				if spot[k] >= digit[i]:
					spot[k] += 1
			spot[i] = digit[i]
		var order: Array[int] = []
		for i in range(levels):
			order.append(i)
		order.sort_custom(func(a: int, b: int) -> bool: return spot[a] < spot[b])
		var cursor := 0
		var x := at.x
		var base_ink := EDGE.darkened(0.2)
		for i in order:
			var run := spot[i] - cursor
			if run > 0:
				_fill(Rect2(x, at.y, run * cell, cell), base_ink)
				x += run * cell
			var width := cell * (e if i == 0 else 1.0)
			var pad := 1.0 if cell >= 5.0 else 0.0
			if width > 2.0 * pad:
				_fill(Rect2(x + pad, at.y + pad, width - 2.0 * pad, cell - 2.0 * pad), _ink(float(i) - 1.0 + e))
			x += width
			cursor = spot[i] + 1
		var rest := objects - cursor
		if rest > 0:
			_fill(Rect2(x, at.y, rest * cell, cell), base_ink)

	func _fill(r: Rect2, ink: Color) -> void:
		var visible := p.bounds.intersection(r)
		if visible.has_area():
			p.canvas.draw_rect(visible, ink)


# Graphs: v labelled points on a ring, every candidate edge present or absent. A
# tap adds a point and its v-1 new candidate edges (the new doublings), in gold.
static func _graph_choices(p: Diagram, n: int, e: float) -> void:
	var v := n + 2
	var area := p.bounds
	var centre := area.get_center()
	var ring_min := 0.45 * minf(area.size.x, area.size.y)
	var radius := lerpf(maxf(ring_min, (v - 1) * 14.0 / TAU), maxf(ring_min, v * 14.0 / TAU), e)
	var at := PackedVector2Array()
	for i in range(v):
		var turn := lerpf(float(i) / maxf(v - 1, 1), float(i) / v, e)
		at.append(centre + Vector2.from_angle(TAU * turn - PI * 0.5) * radius)
	var first := maxi(0, v - 44) # only the newest points keep their edges drawn
	for j in range(first, v):
		var age := float(v - 1 - j) - 1.0 + e
		for i in range(first, j):
			var present := _edge_on(i, j)
			var ink := _age_ink(age) if present else SHADE
			if j == v - 1:
				ink.a = e
			_seg(p, at[i], at[j], ink, 1.2 if present else 0.8)
	for j in range(v):
		if area.has_point(at[j]):
			var dot := GOLD if j == v - 1 else _age_ink(float(v - 1 - j) - 1.0 + e)
			p.canvas.draw_circle(at[j], 3.4 if j == v - 1 else 2.4, dot, true, -1.0, true)


static func _edge_on(i: int, j: int) -> bool:
	var h := ((i + 1) * 73856093) ^ ((j + 1) * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return (h >> 16) & 1 == 1


static func _busy_tape(steps: int) -> Dictionary:
	# Only the proven 107-step trace is simulated.
	var tape := {}
	var head := 0
	var state := 0
	var prior_head := 0
	var prior_state := 0
	var prior_value := 0
	for i in range(mini(steps, 107)):
		prior_head = head
		prior_state = state
		prior_value = int(tape.get(head, 0))
		var instruction: String = BB4[state * 2 + prior_value]
		tape[head] = int(instruction[0])
		head += 1 if instruction[1] == "R" else -1
		state = "ABCD".find(instruction[2])
		if state < 0:
			break
	return {
		"tape": tape, "head": head, "state": state,
		"prior_head": prior_head, "prior_state": prior_state, "prior_value": prior_value,
	}
