extends RefCounted
# Stages 24-28: arrows climb through dimensions. One arrow more nests the whole previous picture
# one dimension deeper, so each stage adds a geometric axis:
#   triple     1D: a chain of power towers receding to a vanishing point; each tower's height is set
#              by the smaller tower behind it. A tap gives the front tower a storey and sends a gold
#              pulse back along the chain; every tower behind gains a storey as it passes.
#   quadruple  2D: rows of chains. A tap pushes the previous whole chain back one row and births a new
#              front row; the pulse sweeps the front chain, then runs back through the rows.
#   quintuple  3D: slices of 2D arrays. A tap folds the previous array into one receding slice.
#   sextuple   4D: an isometric lattice of mini-towers. A tap adds an outer shell (later, a storey to
#              every node); the pulse runs out from the front corner along the lattice edges.
#   variable_arrows climbs those tiers itself: 1D, 2D, 3D, then the lattice, two taps per tier.
# Every picture at state n is a pure function of (n, e); "the previous whole" is the same picture at
# state n - 1. No frames, no text. `p` is large_patterns.gd's Diagram.

const GOLD := Color("#d9c58b")
const GRAY := Color("#8a8678")
const EDGE := Color("#625744")
const WHITE := Color("#e9e6dd")
const KEYS := ["triple", "quadruple", "quintuple", "sextuple"]
const VP_Y := 13.0 # Vanishing point height; its x is the right edge of the drawing area.
const GROUND := 23.0
const RECEDE := 0.76 # Each tower behind is this much smaller.
const SLAB_W := 8.0
const SLAB_H := 4.0
const SHRINK := 0.8 # Each storey is this much smaller than the one below.
const STOREYS_CAP := 24
const TOWERS_CAP := 16 # Past this a tower is under half a unit wide.
const INNER := 4 # Storeys of a tower behind the front one, before taps add more.
const ROWS_CAP := 6
const ROW_RECEDE := 0.66 # Each row behind is this much smaller, pulled toward ROW_ANCHOR.
const ROW_ANCHOR := Vector2(36.0, -12.0)
const SLICES_CAP := 5
const SLICE_ROWS := 3
const SLICE_RECEDE := 0.6
const SLICE_ANCHOR := Vector2(78.0, -2.0)
const LATTICE_CAP := 4
const NODE_STOREYS := 8


static func tap_ms(key: String) -> float:
	return 260.0 if key == "variable_arrows" else 300.0


static func draw(p, key: String, n: int, e: float) -> void:
	if n <= 0:
		e = 1.0
	var s := e * (_span(key, n) + 3.0) - 1.5 # Pulse position, in steps from the front.
	if _dim(key, n) == 4 and _dim(key, n - 1) < 4 and e < 1.0: # variable_arrows entering the lattice.
		_draw_dim(p, key, n - 1, 1.0, false, 1.0 - e, -9.0)
	_draw_dim(p, key, n, e, true, 1.0, s)


static func _draw_dim(p, key: String, n: int, e: float, live: bool, alpha: float, s: float) -> void:
	match _dim(key, n):
		1: _chain(p, Transform2D(), key, n, e, alpha, 0.0, s, 0.0, live)
		2: _rows(p, Transform2D(), key, n, e, alpha, 0.0, s, 0.0, live)
		3: _slices(p, key, n, e, alpha, s, live)
		_: _lattice(p, key, n, e, alpha, s)


# ---- what each stage shows at state n ----

static func _dim(key: String, n: int) -> int:
	if key == "variable_arrows":
		return 1 + mini(maxi(n, 0) / 2, 3)
	return KEYS.find(key) + 1


static func _towers(key: String, n: int) -> int:
	if key == "variable_arrows":
		return mini(maxi(n, 0) + 2, TOWERS_CAP)
	return KEYS.find(key) + 3


static func _row_count(key: String, n: int) -> int:
	if n < 0:
		return 0
	if key == "variable_arrows":
		return SLICE_ROWS if _dim(key, n) > 2 else mini(n, ROWS_CAP)
	return SLICE_ROWS if key == "quintuple" else mini(n + 1, ROWS_CAP)


static func _slice_count(key: String, n: int) -> int:
	if n < 0:
		return 0
	return mini(n - 2 if key == "variable_arrows" else n + 1, SLICES_CAP)


static func _side(key: String, n: int) -> int:
	return clampi(n - 4 if key == "variable_arrows" else n + 1, 1, LATTICE_CAP)


static func _node_storeys(key: String, n: int) -> int:
	return clampi(n - 3 if key == "variable_arrows" else n + 2, 2, NODE_STOREYS)


# Pulse steps across the whole picture: a chain is `towers` steps, a row of chains more, and so on.
static func _span(key: String, n: int) -> float:
	match _dim(key, n):
		1: return float(_towers(key, n))
		2: return float(_towers(key, n) * _row_count(key, n))
		3: return float(_towers(key, n) * SLICE_ROWS * _slice_count(key, n))
	return 3.0 * _side(key, n)


static func _bump(s: float, d: float) -> float:
	return clampf(1.0 - absf(s - d) / 1.5, 0.0, 1.0)


# Ink of material born at tap t: newest is gold, older fades, every fifth tap leaves a pale mark.
static func _ink(n: int, t: int, e: float) -> Color:
	t = maxi(t, 0)
	var age := 0.0 if t >= n else float(n - t) - 1.0 + e
	var ink := GOLD.lerp(EDGE, clampf(age / 5.0, 0.0, 1.0))
	if t > 0 and t % 5 == 0:
		ink = ink.lerp(WHITE, 0.5 * (1.0 - clampf(age / 8.0, 0.0, 1.0)))
	return ink


# Uniform scale by q toward `anchor`.
static func _about(anchor: Vector2, q: float) -> Transform2D:
	return Transform2D(0.0, Vector2(q, q), 0.0, anchor * (1.0 - q))


# ---- 1D: one chain ----

# The chain at state n, drawn through `xf`. `live`: the chain the current tap builds. `tint` pulls
# older copies toward the edge colour; `lag` is the chain's distance from where the pulse starts.
static func _chain(p, xf: Transform2D, key: String, n: int, e: float, alpha: float, tint: float, s: float, lag: float, live: bool) -> void:
	var towers := _towers(key, n)
	var grow := key == "variable_arrows" # A tap adds a tower at the front; the old chain recedes.
	var t := e if live and n > 0 else 1.0
	var half: float = p.bounds.size.x / p.unit * 0.5 # Half the drawing width in grid units (the grid itself is only 72 wide).
	var front_x: float = 36.0 - half + 9.0
	var vp_x: float = 36.0 + half - 3.0
	for j in range(towers - 1, -1, -1): # Back to front.
		var z := float(j)
		if grow and live and j > 0:
			z = float(j - 1) + t # Tower j-1 of the old chain, one step further back after the tap.
		var q := pow(RECEDE, z)
		var cx: float = vp_x + (front_x - vp_x) * q
		var base := VP_Y + (GROUND - VP_Y) * q
		var fade := clampf(1.0 - z / TOWERS_CAP, 0.0, 1.0) * alpha
		var bump := 0.0 if live and j == 0 else _bump(s, lag + j)
		if grow:
			var ink := _ink(n, n - j, e).lerp(EDGE, tint).lerp(GOLD, bump * 0.7)
			ink.a = (t if live and j == 0 else 1.0) * fade
			_pagoda(p, xf, cx, base, 1.25 * q, INNER + 1, 0.0, func(_u): return ink)
		elif j == 0:
			_front(p, xf, cx, base, 1.25 * q, n, e if live else 1.0, fade, tint, bump)
		else:
			# Back towers gain a storey per tap, fading in as the pulse arrives.
			var extra := mini(n, STOREYS_CAP - INNER)
			var last := INNER + extra - 1
			var arrive := clampf(s - lag - j, 0.0, 1.0) if live and n > 0 and n <= STOREYS_CAP - INNER else 1.0
			var rest := GRAY.lerp(EDGE, clampf(z / 5.0 + tint, 0.0, 1.0))
			var lit := Color(rest.lerp(GOLD, bump * 0.7), fade)
			_pagoda(p, xf, cx, base, 1.25 * q, INNER + extra, 0.0, func(u): return Color(lit, lit.a * (arrive if u == last else 1.0)))


# The front tower: n+2 storeys. A tap adds a full-size base and the old tower shrinks one step up
# into its exponent.
static func _front(p, xf: Transform2D, cx: float, base: float, s: float, n: int, e: float, alpha: float, tint: float, bump: float) -> void:
	var tone := func(c: Color, a: float) -> Color:
		return Color(c.lerp(EDGE, tint).lerp(GOLD, bump * 0.7), a * alpha)
	if n == 0:
		_pagoda(p, xf, cx, base, s, 2, 0.0, func(u): return tone.call(_ink(0, -u, 1.0), 1.0))
		return
	_pagoda(p, xf, cx, base, s, mini(n + 1, STOREYS_CAP), e, func(u): return tone.call(_ink(n, n - 1 - u, e), 1.0))
	_pagoda(p, xf, cx, base, s, 1, 0.0, func(_u): return tone.call(_ink(n, n, e), e))


# Storeys u = 0.. of a tower, each SHRINK times smaller than the one below; `shift` slides them up.
static func _pagoda(p, xf: Transform2D, cx: float, base: float, s: float, count: int, shift: float, ink: Callable) -> void:
	var zoom := xf.x.x
	for u in range(count):
		var v := u + shift
		var k := pow(SHRINK, v)
		var w := SLAB_W * k * s
		if w * zoom < 0.3:
			break
		var c: Color = ink.call(u)
		if c.a <= 0.0:
			continue
		var lift := SLAB_H * (1.0 + SHRINK) * 0.5 * (1.0 - k) / (1.0 - SHRINK) * s
		var h := SLAB_H * 0.78 * s * k
		var cy := base - SLAB_H * 0.78 * s * 0.5 - lift
		var gap := w * 0.04
		_box(p, xf, cx - w * 0.5, cy - h * 0.5, w * 0.5 - gap, h, c)
		_box(p, xf, cx + gap, cy - h * 0.5, w * 0.5 - gap, h, c)


static func _box(p, xf: Transform2D, x: float, y: float, w: float, h: float, c: Color) -> void:
	var at := xf * Vector2(x, y)
	p.box(at.x, at.y, w * xf.x.x, h * xf.x.x, c)


# ---- 2D: rows of chains. Row r is the chain at state n - r, pushed r rows back. ----

static func _rows(p, xf: Transform2D, key: String, n: int, e: float, alpha: float, tint: float, s: float, lag: float, live: bool) -> void:
	var t := e if live and n > 0 else 1.0
	var rows := _row_count(key, n)
	var shown := maxi(rows, _row_count(key, n - 1) + 1) if live and n > 0 else rows # Plus the row leaving.
	var towers := _towers(key, n)
	for r in range(shown - 1, -1, -1):
		var z := maxf(float(r) - (1.0 - t), 0.0)
		var a := alpha * (t if live and r == 0 and n > 0 else 1.0) * (1.0 - t if r >= rows else 1.0)
		if a <= 0.0 or n - r < 0:
			continue
		var rxf := xf * _about(ROW_ANCHOR, pow(ROW_RECEDE, z))
		_chain(p, rxf, key, n - r, e if r == 0 else 1.0, a, minf(tint + z * 0.22, 0.9), s, lag + r * towers, live and r == 0)


# ---- 3D: slices. Slice k is the whole 2D array at state n - k, folded k slices back. ----

static func _slices(p, key: String, n: int, e: float, alpha: float, s: float, live: bool) -> void:
	var t := e if live and n > 0 else 1.0
	var slices := _slice_count(key, n)
	var shown := maxi(slices, _slice_count(key, n - 1) + 1) if live and n > 0 else slices
	var per := float(_towers(key, n) * SLICE_ROWS)
	for k in range(shown - 1, -1, -1):
		var z := maxf(float(k) - (1.0 - t), 0.0)
		var a := alpha * (t if live and k == 0 and n > 0 else 1.0) * (1.0 - t if k >= slices else 1.0)
		if a <= 0.0 or n - k < 0:
			continue
		var kxf := _about(SLICE_ANCHOR, pow(SLICE_RECEDE, z))
		_rows(p, kxf, key, n - k, e if k == 0 else 1.0, a, minf(z * 0.3, 0.9), s, k * per, live and k == 0)


# ---- 4D: an isometric lattice of mini-towers; node (i, j, l) is i + j + l steps from the front. ----

static func _lattice_unit(side: int) -> float:
	return minf(5.0, 20.0 / (2.6 * (side - 1) + 1.6))


static func _lattice(p, key: String, n: int, e: float, alpha: float, s: float) -> void:
	var side := _side(key, n)
	var before := _side(key, n - 1) if n > 0 and _dim(key, n - 1) == 4 else 0 # 0: the whole lattice is new.
	var storeys := _node_storeys(key, n)
	var storeys_before := _node_storeys(key, n - 1) if before > 0 else storeys
	var a := lerpf(_lattice_unit(before), _lattice_unit(side), e) if before > 0 else _lattice_unit(side)
	var lift := Vector2(0.0, -0.3 * a)
	var width: float = maxf(0.8, 0.25 * a * p.unit)
	for d in range(3 * (side - 1), -1, -1): # Back to front.
		var bump := _bump(s, float(d))
		var edge := EDGE.lerp(GOLD, maxf(bump, _bump(s, d + 1.0)) * 0.8)
		var rest := GOLD.lerp(EDGE, clampf(float(d) / (3.0 * side), 0.0, 0.8)).lerp(WHITE, bump * 0.6)
		var top := GOLD.lerp(WHITE, bump * 0.6)
		for i in range(mini(d, side - 1), -1, -1):
			for j in range(mini(d - i, side - 1), -1, -1):
				var l := d - i - j
				if l >= side:
					continue
				var shell := (e if maxi(i, maxi(j, l)) >= before else 1.0) * alpha
				var here := _iso(i, j, l, a)
				for o in [Vector3i(i + 1, j, l), Vector3i(i, j + 1, l), Vector3i(i, j, l + 1)]:
					if o.x >= side or o.y >= side or o.z >= side:
						continue
					var newer := maxi(o.x, maxi(o.y, o.z)) >= before
					p.line(p.origin + (here + lift) * p.unit, p.origin + (_iso(o.x, o.y, o.z, a) + lift) * p.unit, Color(edge, 0.85 * (e if newer else 1.0) * alpha), width)
				var ink := func(u):
					var grown := e if u >= storeys_before else 1.0
					return Color(top if u == storeys - 1 else rest, shell * grown)
				_pagoda(p, Transform2D(), here.x, here.y, a * 0.11, storeys, 0.0, ink)


static func _iso(i: int, j: int, l: int, a: float) -> Vector2:
	return Vector2(36.0 + (i - j) * a * 1.6, GROUND - (i + j) * a * 0.55 - l * a * 1.5)
