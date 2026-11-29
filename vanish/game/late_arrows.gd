extends RefCounted
# Stages 24-28: arrow towers as recursion depth. A level-k structure is a row of
# counter cells and every cell holds a level-(k-1) structure. A tap adds a cell
# to the top counter (24-27: deeper stage = deeper nesting) or wraps the whole
# figure as one cell of a new outer level (28). No frames, no text.
# `p` is large_patterns.gd's Diagram (untyped to avoid a cyclic preload).

const GOLD := Color("#d9c58b")
const GRAY := Color("#8a8678")
const KEYS := ["triple", "quadruple", "quintuple", "sextuple"]
const WINDOW := 5 # Counter cells in view; a longer counter scrolls past.
const SLOT := 13.0


static func tap_ms(key: String) -> float:
	return 240.0 if key == "variable_arrows" else 300.0


static func draw(p, key: String, n: int, e: float) -> void:
	if key == "variable_arrows":
		_wrap(p, n, e)
	else:
		_counter(p, KEYS.find(key) + 2, n, e)


# One nested structure in a rect, alternating split axis per level; leaves too
# small to see are drawn solid. `vary` lets neighbouring cells differ in fan-out.
static func _nest(p, x: float, y: float, w: float, h: float, depth: int, seed: int, ink: Color, vary := true) -> void:
	if depth == 0 or w * h < 0.5 or minf(w, h) < 0.5:
		p.box(x, y, w, h, ink)
		return
	var k := 2 + ((((seed * 73856093) ^ (depth * 19349663)) >> 5) & 1 if vary else 0)
	var side := w if depth % 2 == 0 else h
	var gap := minf(0.5, side * 0.1)
	var step := (side - gap * (k - 1)) / k
	for i in range(k):
		var off := i * (step + gap)
		if depth % 2 == 0:
			_nest(p, x + off, y, step, h, depth - 1, seed * 5 + i + 1, ink, vary)
		else:
			_nest(p, x, y + off, w, step, depth - 1, seed * 5 + i + 1, ink, vary)


# Counter row of n+2 cells, each a depth-`depth` structure; the newest cell grows
# in gold at the right and the row scrolls once the window is full.
static func _counter(p, depth: int, n: int, e: float) -> void:
	var count := n + 2
	var span := float(count - 2) + e if n > 0 else 1.0
	var anchor := span - (WINDOW - 1) * 0.5 if span > WINDOW - 1 else span * 0.5
	for j in range(maxi(0, count - WINDOW - 2), count):
		var fresh := j == count - 1 and n > 0
		var grow := e if fresh else 1.0
		var cx := 36.0 + (j - anchor) * SLOT
		var edge := clampf(1.0 - maxf(absf(cx - 36.0) - 26.0, 0.0) / 10.0, 0.0, 1.0)
		var ink := GRAY
		if fresh:
			ink = GOLD
		elif j == count - 2 and n > 0:
			ink = GOLD.lerp(GRAY, e)
		var w := 10.0 * grow
		_nest(p, cx - w * 0.5, 3.0, w, 19.0, depth, j, Color(ink, edge * (0.45 + 0.55 * grow)))


# Fixed-size figure of depth n+1: each tap shrinks the whole into one half of a
# new outer level and fills the other half with a gold sibling.
static func _wrap(p, n: int, e: float) -> void:
	var depth := mini(n, 40) + 1
	var t := e if n > 0 else 1.0
	var whole := Rect2(8, 2, 56, 21)
	if n == 0:
		_nest(p, whole.position.x, whole.position.y, whole.size.x, whole.size.y, depth, 0, GRAY, false)
		return
	var split_x := depth % 2 == 0
	var side := whole.size.x if split_x else whole.size.y
	var gap := minf(0.5, side * 0.1)
	var half := (side - gap) * 0.5
	var old := Rect2(whole.position, Vector2(half, whole.size.y) if split_x else Vector2(whole.size.x, half))
	var fresh := Rect2(whole.position + (Vector2(half + gap, 0) if split_x else Vector2(0, half + gap)), old.size)
	var r := Rect2(whole.position.lerp(old.position, t), whole.size.lerp(old.size, t))
	_nest(p, r.position.x, r.position.y, r.size.x, r.size.y, depth - 1, 0, GRAY, false)
	_nest(p, fresh.position.x, fresh.position.y, fresh.size.x, fresh.size.y, depth - 1, 0, Color(GOLD.lerp(GRAY, e * 0.6), t), false)
