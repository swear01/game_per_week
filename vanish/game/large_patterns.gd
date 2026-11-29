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
const FIB_PITCH := 2.55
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


static func _fibonacci(p: Diagram, n: int, phase: float) -> void:
	var source := Vector2(7, 5.5)
	var result := Vector2(34, 11)
	if n > 5:
		# Keep the same total width when literal cells no longer fit. The
		# ratio follows r → 1/(1+r) and stabilizes at screen precision.
		var ratio := 1.0
		for i in range(1, mini(n, 40)):
			ratio = 1.0 / (1.0 + ratio)
		var total_width := 13.0 * FIB_PITCH
		var base_width := total_width / (1.0 + ratio)
		var added_width := total_width - base_width
		p.box(source.x, source.y, added_width, 2.5, EDGE)
		p.box(result.x, result.y, base_width, 2.5, GRAY)
		p.box(result.x + base_width, result.y, added_width, 2.5, GOLD)
		return

	var earlier := 1
	var current := 1
	for i in range(n - 1):
		var next := earlier + current
		earlier = current
		current = next
	_fib_tiles(p, source, earlier, EDGE)
	_fib_tiles(p, result, current, GRAY)
	if n == 0:
		_fib_tiles(p, source, earlier, GOLD)
		return

	# Leave the current term in place. Its new neighbors are the earlier term,
	# which slides above the row and joins it at the open end.
	var end := result + Vector2(current * FIB_PITCH, 0)
	var slide := minf(phase / 0.75, 1)
	var drop := clampf((phase - 0.55) / 0.45, 0, 1)
	var moving := Vector2(lerpf(source.x, end.x, slide), lerpf(source.y, end.y, drop))
	_fib_tiles(p, moving, earlier, GOLD)


static func _fib_tiles(p: Diagram, at: Vector2, amount: int, ink: Color) -> void:
	for i in range(amount):
		p.box(at.x + i * FIB_PITCH, at.y, FIB_PITCH - 0.55, 2.5, ink)


static func _double(p: Diagram, n: int, phase: float) -> void:
	if n == 0:
		_pile(p, 33, 15, 1, GOLD)
		return
	var prior := 1 << mini(n - 1, 2)
	_pile(p, 20, 17, prior, GRAY)
	p.arrow(33, 11, 9)
	_pile(p, 49, 18, prior, GRAY)
	var arrive := lerpf(51.0, 58.0, phase) if n <= 3 else 58.0
	_pile(p, arrive, 18, prior, GOLD)


static func _pile(p: Diagram, x: float, floor_y: float, amount: int, ink: Color) -> void:
	for i in range(amount):
		p.box(x, floor_y - (i + 1) * 2, 5, 1, ink)


static func _pi(p: Diagram, n: int, phase: float) -> void:
	var known := Growth.PI_DIGITS.length()
	if n >= known + 6:
		# Keep the known prefix separate from the new, uncomputed place.
		for i in range(3):
			_digit_slot(p, 12 + i * 8, i, false, 1.0)
		_digit_slot(p, 53, -1, true, 1.0)
		return
	var count := mini(n, 6) + 1
	for slot in count:
		var active := slot == count - 1
		var index := n - count + 1 + slot
		var rise := phase if active and n > 0 and n < known else 1.0
		_digit_slot(p, 8 + slot * 8, index, active, rise)


static func _digit_slot(p: Diagram, x: float, index: int, active: bool, rise: float) -> void:
	if index < 0 or index >= Growth.PI_DIGITS.length():
		# Unknown place: a lone dot above the baseline; a known 0 is a bar sitting on it.
		p.dot(x + 3.5, 12, GOLD, 1.8)
		return
	# Height encodes its digit; a known zero is the shortest bar.
	var digit := int(Growth.PI_DIGITS[index])
	var height := (1.0 + digit * 1.25) * rise
	p.box(x + 1.5, 19 - height, 4, height, GOLD if active else GRAY)


static func _insert(p: Diagram, n: int, phase: float) -> void:
	if n == 0:
		p.box(31, 13, 5, 3, GRAY)
		p.box(38, 13, 5, 3, GRAY)
		return
	var slots := mini(n, 5) + 2
	var selected := slots - 1
	for i in range(slots):
		var x := 9 + i * 8
		if i < slots - 1:
			p.box(x + 2, 16, 5, 3, GRAY)
		p.box(x, 17, 1, 2, GOLD if i == selected else EDGE)
	var y := lerpf(4.0, 12.0, phase) if n <= 5 else 12.0
	p.box(8 + selected * 8, y, 2, 3, GOLD)


static func _graph_choices(p: Diagram, n: int, phase: float) -> void:
	var points := [
		Vector2(19, 12), Vector2(28, 7), Vector2(28, 18),
		Vector2(21, 4), Vector2(21, 21), Vector2(37, 14),
	]
	var limit := mini(n, points.size() - 1) + 1
	var destination := Vector2(57, 12)
	var progress := phase if n > 0 and n < points.size() else 1.0
	for i in range(limit):
		for j in range(i):
			p.stroke(points[j], points[i], SHADE)
	for i in range(limit):
		# A dash marks an available edge to the new point, not a chosen edge.
		var from_new: Vector2 = points[i] - destination
		var direction := from_new.normalized()
		var length := (from_new.length() - 3.0) * progress
		var start := 2.5
		while start + 0.6 < length:
			p.stroke(destination + direction * start, destination + direction * minf(start + 2.0, length), GOLD)
			start += 4.0
		p.dot(points[i].x, points[i].y, GRAY, 1.4)
	p.dot(destination.x, destination.y, GOLD, lerpf(1.4, 2.0, progress))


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
