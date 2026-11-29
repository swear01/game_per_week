extends RefCounted
# Native motion for stages 20-29. A tap replays the one real step n-1 -> n:
# only stage objects that stand for the math are drawn, no frames, no text.
# `p` is large_patterns.gd's Diagram (untyped here to avoid a cyclic preload).

const GOLD := Color("#d9c58b")
const GRAY := Color("#8a8678")
const EDGE := Color("#625744")
const SHADE := Color("#383125")
const CAP := 5 # Operand bars beyond this are a sampled window, not the true count.


static func tap_ms(key: String) -> float:
	match key:
		"square", "tower_double", "tower_in_tower", "triple", "quadruple", "quintuple", "sextuple": return 300.0
		"growing_power", "tower", "variable_arrows": return 240.0
	return 0.0


static func draw(p, key: String, n: int, e: float) -> void:
	match key:
		"square": _square(p, n, e)
		"growing_power": _growing_power(p, n, e)
		"tower": _tower(p, n, e)
		"tower_double": _tower_double(p, n, e)
		"tower_in_tower": _tower_in_tower(p, n, e)
		"variable_arrows": _variable(p, n, e)
		_: _arrows(p, key, n, e)


static func _span(e: float, from: float, to: float) -> float:
	return clampf((e - from) / (to - from), 0.0, 1.0)


static func _bump(e: float, from: float, to: float) -> float:
	return sin(PI * _span(e, from, to))


static func _units(p, x: float, y: float, amount: int, ink: Color) -> void:
	for i in range(amount):
		p.box(x + i * 3, y, 2, 2, ink)


# ---- stages 19-23: pictures that accumulate. Everything is a pure function of (n, e). ----

const WHITE := Color("#e9e6dd")
const VIEW := Vector2(36, 12.5) # Centre of the 72x25 diagram grid; figures stay on this axis.
const SLAB_W := 8.0
const SLAB_H := 4.0
const SHRINK := 0.8 # Each exponent storey is this much smaller than the one below.
const DOUBLE := 0.6 # The copy on top of a doubled tower is this much smaller.
const RING_CAP := 119 # Past this many copies a ring is already a solid band of dots.


# Ink of material built at tap `t`, seen at state n: the newest tap is gold, older ones fade,
# and every fifth tap leaves a pale mark so a resting frame also reads as a ruler of n.
static func _ink(n: int, t: int, e: float) -> Color:
	t = maxi(t, 0)
	var age := 0.0 if t >= n else float(n - t) - 1.0 + e
	var ink := GOLD.lerp(EDGE, clampf(age / 5.0, 0.0, 1.0))
	if t > 0 and t % 5 == 0:
		ink = ink.lerp(WHITE, 0.5 * (1.0 - clampf(age / 8.0, 0.0, 1.0)))
	return ink


# v -> v²: the whole previous picture shrinks into the middle cell of a 3x3 grid and the
# camera zooms out; the eight new cells are the ring the squaring added.
static func _square(p, n: int, e: float) -> void:
	_carpet(p, VIEW, 22.0 if n == 0 else 22.0 * pow(3.0, 1.0 - e), 0, n, e)


static func _carpet(p, c: Vector2, size: float, level: int, n: int, e: float) -> void:
	var t := n - level # The tap that added this ring.
	if level >= n or size < 0.6: # The original block, or a ring too small to resolve.
		p.box(c.x - size * 0.5, c.y - size * 0.5, size, size, _ink(n, 0 if level >= n else t, e))
		return
	var cell := size / 3.0
	var gap := cell * 0.08
	var ink := Color(_ink(n, t, e), _span(e, 0.0, 0.6) if level == 0 else 1.0)
	for iy in range(-1, 2):
		for ix in range(-1, 2):
			if ix == 0 and iy == 0:
				_carpet(p, c, cell, level + 1, n, e)
			else:
				p.box(c.x + ix * cell - cell * 0.5 + gap, c.y + iy * cell - cell * 0.5 + gap, cell - 2 * gap, cell - 2 * gap, ink)


# v -> v^(n+1): n+1 copies of the old picture sit on a ring; each copy is itself such a ring.
# The old picture flies out to one place on the ring and duplicates of it appear beside it.
static func _growing_power(p, n: int, e: float) -> void:
	var radius := 11.5
	if n == 0:
		_ring(p, VIEW, radius, 0, 0, 1.0, -1, 1.0)
		return
	var k := mini(n, RING_CAP) + 1
	var s := sin(PI / k)
	var r := radius * s / (1.0 + s)
	for i in range(k - 1, -1, -1): # Copy 0 (the old picture) is drawn last, on top.
		var theta := TAU * i / k
		var at := VIEW + Vector2(sin(theta), -cos(theta)) * (radius - r) * e
		_ring(p, at, lerpf(radius, r, e), n - 1, n, e, -1 if i == 0 else n, 1.0 if i == 0 else _span(e, 0.05, 0.5))


# A node of level L: L+1 copies of level L-1 on a ring; level 0 is one dot. `t` is the tap
# whose duplicate this dot belongs to (-1: not yet decided, the original).
static func _ring(p, c: Vector2, radius: float, level: int, n: int, e: float, t: int, alpha: float) -> void:
	var k := mini(level, RING_CAP) + 1
	var s := sin(PI / k)
	var r := radius * s / (1.0 + s)
	if level == 0 or r < 0.25: # A leaf, or a copy too small to show its own ring.
		p.dot(c.x, c.y, Color(_ink(n, t, e), alpha), radius * 0.9)
		return
	for i in range(k):
		var theta := TAU * i / k
		_ring(p, c + Vector2(sin(theta), -cos(theta)) * (radius - r), r, level - 1, n, e, t if i == 0 else (level if t < 0 else t), alpha)


# One storey of a power tower of 2s: a slab of two blocks.
static func _slab(p, cx: float, cy: float, w: float, h: float, ink: Color) -> void:
	var gap := w * 0.04
	p.box(cx - w * 0.5, cy - h * 0.5, w * 0.5 - gap, h, ink)
	p.box(cx + gap, cy - h * 0.5, w * 0.5 - gap, h, ink)


# Storey u of a tower (u = 0 is the base, each next one is SHRINK times smaller and sits on
# top: the old tower becomes the exponent of the new base). `scale` shrinks the whole tower.
static func _storey(p, cx: float, bottom: float, scale: float, u: float, ink: Color) -> void:
	var k := pow(SHRINK, u)
	var lift := SLAB_H * (1.0 + SHRINK) * 0.5 * (1.0 - k) / (1.0 - SHRINK)
	var h := SLAB_H * 0.78 * scale
	_slab(p, cx, bottom - h * 0.5 - lift * scale, SLAB_W * k * scale, h * k, ink)


# Tap: a new full-size base appears and the whole old tower shrinks one step up into its exponent.
static func _tower(p, n: int, e: float) -> void:
	_chain(p, 36.0, 23.0, 1.0, n, e)


static func _chain(p, cx: float, bottom: float, scale: float, n: int, e: float) -> void:
	for i in range(mini(n, 24)):
		_storey(p, cx, bottom, scale, i + e, _ink(n, n - 1 - i, e))
	_storey(p, cx, bottom, scale, 0.0, Color(_ink(n, n, e), e if n > 0 else 1.0))


# Height h -> 2h: a copy of the whole tower is stacked onto itself, as the exponent, smaller.
# The figure's height is capped at the view, so everything older is pulled back and shrinks.
static func _tower_double(p, n: int, e: float) -> void:
	if n == 0:
		_pile(p, 36.0, 23.5, SLAB_H, 0, 1.0, -1, 0, 1.0, 1.0)
		return
	var whole := _pile_height(n)
	var base := lerpf(_pile_height(n - 1), whole / (1.0 + DOUBLE), e)
	_pile(p, 36.0, 23.5, base, n - 1, 1.0, -1, n, e, 1.0)
	var top := lerpf(_pile_height(n - 1), DOUBLE * whole / (1.0 + DOUBLE), e)
	_pile(p, 36.0, 23.5 - base * e, top, n - 1, lerpf(1.0, DOUBLE, e), n, n, e, _span(e, 0.05, 0.5))


static func _pile_height(n: int) -> float:
	return minf(22.0, SLAB_H * pow(1.0 + DOUBLE, mini(n, 60)))


# Level m of the doubled tower, `h` tall: itself plus a smaller copy on top. A part too short to
# show its storeys is one thin slab. `r` is its width relative to the base slab.
static func _pile(p, cx: float, base: float, h: float, m: int, r: float, t: int, n: int, e: float, alpha: float) -> void:
	if m == 0 or h < 1.0:
		_slab(p, cx, base - h * 0.4, SLAB_W * r, maxf(h * 0.8, 0.2), Color(_ink(n, t, e), alpha))
		return
	var bottom := h / (1.0 + DOUBLE)
	_pile(p, cx, base, bottom, m - 1, r, t, n, e, alpha)
	_pile(p, cx, base - bottom, bottom * DOUBLE, m - 1, r * DOUBLE, m if t < 0 else t, n, e, alpha)


# Inner tower (right) gains a storey. Its value is the outer tower's height (left), which jumps
# to 2, 4, 16, then beyond the view; each newly reached storey rises into place.
static func _tower_in_tower(p, n: int, e: float) -> void:
	var reach := [2, 4, 16, 24]
	var before: int = reach[mini(maxi(n - 1, 0), 3)] if n > 0 else 0
	var now: int = reach[mini(n, 3)]
	for j in range(now):
		var born := 0 if j < 2 else 1 if j < 4 else 2 if j < 16 else 3
		var grown := 1.0 if j < before else _span(e, 0.6 * (j - before) / (now - before), 0.6 * (j - before) / (now - before) + 0.4)
		_storey(p, 22.0, 23.0, 1.0, j, Color(_ink(n, born, e), grown))
	_chain(p, 54.0, 23.0, 0.55, n, e)


# a ↑^k b: the lower row applies one lower operator to the previous value and
# feeds it back as the right operand, which gains one bar.
static func _arrows(p, key: String, n: int, e: float) -> void:
	var rank := 3 + ["triple", "quadruple", "quintuple", "sextuple"].find(key)
	var grown := n <= CAP # Before the cap the pile gains a bar; after it, it scrolls.
	var bars := mini(n, CAP) + (1 if rank == 3 else 2)
	var feed := _bump(e, 0.0, 0.55)
	var carry := _bump(e, 0.3, 0.85)
	var land := _span(e, 0.6, 1.0) if n > 0 else 1.0
	if n == 0:
		feed = 0.0
		carry = 0.0
	_units(p, 8, 11, 2, GRAY)
	p.arrows_up(35.0 - rank * 2, 6, rank, GOLD)
	p.stroke(Vector2(35, 12), Vector2(35, 15), EDGE.lerp(GOLD, feed))
	p.arrows_up(35.0 - (rank - 1) * 2, 16, rank - 1, GRAY.lerp(GOLD, feed))
	p.arrow(49, 19, 10, EDGE.lerp(GOLD, carry))
	for i in range(bars - 1 if grown else bars):
		var slot := float(i) - (0.0 if grown else land)
		var ink := GRAY
		if i == (bars - 2 if grown else bars - 1):
			ink = GOLD.lerp(GRAY, land)
		var alpha := 1.0 - land if not grown and i == 0 else 1.0
		p.box(55, 17 - (slot + 1) * 2, 5, 1, Color(ink, alpha))
	if grown:
		p.box(55, 17 - bars * 2, 5.0 * land, 1, GOLD)
	else:
		p.box(55, 17 - (bars - land + 1) * 2, 5, 1, Color(GOLD, land))


static func _up(p, x: float, y: float, grow: float, ink: Color) -> void:
	var tip := Vector2(x + 1, y)
	p.stroke(tip + Vector2(0, 4.5 * grow), tip, ink)
	p.stroke(tip + Vector2(-1.25, 1.5) * grow, tip, ink)
	p.stroke(tip + Vector2(1.25, 1.5) * grow, tip, ink)


# 3 ↑^k 3: the arrow count rises by one; past six the row scrolls through a window.
static func _variable(p, n: int, e: float) -> void:
	var e_new := e if n > 0 else 1.0
	var rank := mini(n, 5) + 1
	var scrolls := n > 5
	_units(p, 8, 11, 3, GRAY)
	_units(p, 55, 15, 3, GRAY)
	var old := rank if scrolls else rank - 1
	var origin := 35.0 - rank * 2 if scrolls else lerpf(35.0 - old * 2, 35.0 - rank * 2, e_new)
	for j in range(old):
		var slot := float(j) - (e_new if scrolls else 0.0)
		var ink := GRAY
		if j == old - 1:
			ink = GOLD.lerp(GRAY, e_new)
		var alpha := 1.0 - e_new if scrolls and j == 0 else 1.0
		_up(p, origin + slot * 4, 6, 1.0, Color(ink, alpha))
	var at := float(rank - 1) + ((1.0 - e_new) if scrolls else 0.0)
	_up(p, origin + at * 4, 6, 1.0, Color(GOLD, e_new))
