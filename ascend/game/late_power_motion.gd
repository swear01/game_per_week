extends RefCounted
# Native motion for stages 20-29. A tap replays the one real step n-1 -> n:
# only stage objects that stand for the math are drawn, no frames, no text.
# `p` is large_patterns.gd's Diagram (untyped here to avoid a cyclic preload).

const LateArrows = preload("res://late_arrows.gd")
const GOLD := Color("#d9c58b")
const GRAY := Color("#8a8678")
const EDGE := Color("#625744")
const SHADE := Color("#383125")


static func tap_ms(key: String) -> float:
	match key:
		"square", "tower_double", "tower_in_tower": return 300.0
		"growing_power", "tower": return 240.0
		"triple", "quadruple", "quintuple", "sextuple", "variable_arrows": return LateArrows.tap_ms(key)
	return 0.0


static func draw(p, key: String, n: int, e: float) -> void:
	match key:
		"square": _square(p, n, e)
		"growing_power": _growing_power(p, n, e)
		"tower": _tower(p, n, e)
		"tower_double": _tower_double(p, n, e)
		"tower_in_tower": _tower_in_tower(p, n, e)
		_: LateArrows.draw(p, key, n, e)


static func _span(e: float, from: float, to: float) -> float:
	return clampf((e - from) / (to - from), 0.0, 1.0)


static func _bump(e: float, from: float, to: float) -> float:
	return sin(PI * _span(e, from, to))


# ---- stages 19-23: pictures that accumulate. Everything is a pure function of (n, e). ----

const WHITE := Color("#e9e6dd")
const VIEW := Vector2(36, 12.5) # Centre of the 72x25 diagram grid; figures stay on this axis.
const SLAB_W := 8.0
const SLAB_H := 4.0
const SHRINK := 0.8 # Each exponent storey is this much smaller than the one below.
const DOUBLE := 0.6 # The copy on top of a doubled tower is this much smaller.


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


# v -> v^(n+1): every tap gives each twig three new twigs (one more power of 3 leaves). The
# camera rides the straight-up path so the newest generation keeps one on-screen size; the old
# tree swells below it and ends up as the trunk.
const BOUGH_RATIO := 0.62
const BOUGH_TIP := 4.2 # On-screen length of the newest twigs, in grid units.
const BOUGH_ANGLE := 0.72
const BOUGH_WINDOW := 5 # Generations drawn below the frontier; older ones are one plain trunk line.


static func _growing_power(p, n: int, e: float) -> void:
	n = mini(n, 200) # The picture is frontier-relative; this only keeps pow() finite.
	var zoom := BOUGH_TIP / pow(BOUGH_RATIO, maxf(n - 1.0 + e, 0.0)) if n > 0 else BOUGH_TIP
	var first := maxi(n - BOUGH_WINDOW, 0)
	var rise := 0.0 # Height of the straight path from the first drawn generation to the tip.
	for g in range(first, n + 1):
		rise += zoom * pow(BOUGH_RATIO, g) * (1.0 if g < n else e)
	var start := Vector2(VIEW.x, 7.0 + rise)
	if first > 0: # Older generations: the trunk running down out of view.
		_bough_line(p, start + Vector2(0, 40), start, EDGE, 1.2)
	_bough(p, start, 0.0, first, n, e, zoom)


static func _bough(p, at: Vector2, angle: float, g: int, n: int, e: float, zoom: float) -> void:
	var length := zoom * pow(BOUGH_RATIO, g) * (e if g == n else 1.0)
	if length < 0.06:
		return
	var to := at + Vector2(sin(angle), -cos(angle)) * length
	var reach := zoom * pow(BOUGH_RATIO, g) * 3.4
	var view := Rect2(0, 0, 72, 25).grow(reach)
	if not view.has_point(at):
		return
	_bough_line(p, at, to, _ink(n, g, e), clampf(length * 0.16, 0.25, 1.4))
	if g >= n:
		return
	for turn in [-BOUGH_ANGLE, 0.0, BOUGH_ANGLE]:
		_bough(p, to, angle + turn, g + 1, n, e, zoom)


# A line `w` grid units thick; the diagram clips it to the area and fades it at the top and bottom.
static func _bough_line(p, a: Vector2, b: Vector2, ink: Color, w: float) -> void:
	p.line(p.origin + a * p.unit, p.origin + b * p.unit, ink, maxf(0.8, w * p.unit))


# One storey of a power tower of 2s: a slab of two blocks.
static func _slab(p, cx: float, cy: float, w: float, h: float, ink: Color) -> void:
	var gap := w * 0.04
	p.box(cx - w * 0.5, cy - h * 0.5, w * 0.5 - gap, h, ink)
	p.box(cx + gap, cy - h * 0.5, w * 0.5 - gap, h, ink)


# Storey u of a tower (u = 0 is the base, each next one is SHRINK times smaller and sits on
# top: the old tower becomes the exponent of the new base). `scale` shrinks the whole tower.
static func _storey(p, cx: float, bottom: float, scale: float, u: float, ink: Color) -> void:
	var k := pow(SHRINK, u)
	var h := SLAB_H * 0.78 * scale
	_slab(p, cx, _top(bottom, scale, u) + h * k * 0.5, SLAB_W * k * scale, h * k, ink)


# y of the top edge of storey u (u >= 0) of a tower built by _storey.
static func _top(bottom: float, scale: float, u: float) -> float:
	var k := pow(SHRINK, maxf(u, 0.0))
	var lift := SLAB_H * (1.0 + SHRINK) * 0.5 * (1.0 - k) / (1.0 - SHRINK)
	return bottom - (lift + SLAB_H * 0.78 * k) * scale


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


# Inner tower (left) gains a storey; its value is the outer tower's height (right), which jumps to 2, 4, 16, then
# beyond the view. An arrow from the inner top to the outer top says "this value is that height"; each newly
# reached outer storey rises into place.
static func _tower_in_tower(p, n: int, e: float) -> void:
	_chain(p, 20.0, 23.0, 0.55, n, e)
	var inner_top := _top(23.0, 0.55, minf(maxf(0.0, n + e - 1.0), 24.0))
	var from := Vector2(20.0 + SLAB_W * 0.55 * 0.5 + 2.0, inner_top)
	if n >= 4:
		if n == 4:
			_outer_reached(p, 3, 1.0, 1.0 - e)
		_outer_rising(p, n, e, from)
		return
	var tip := _outer_reached(p, n, e, 1.0)
	# The tip rides the newest outer storey, on the same stagger as the storeys rise.
	_arrow(p, from, Vector2(54.0 - SLAB_W * 0.5 - 2.0, _top(23.0, 1.0, tip - 1.0)), EDGE)


# Taps 0..3: the outer tower stands 2, 4, 16, then 24 storeys (its tip already past resolving); returns how
# many stand so far.
static func _outer_reached(p, n: int, e: float, alpha: float) -> float:
	var reach := [2, 4, 16, 24]
	var before: int = reach[n - 1] if n > 0 else 0
	var now: int = reach[n]
	var tip := float(before) # Storeys standing so far, counting a rising one by how far it has grown.
	for j in range(now):
		var born := 0 if j < 2 else 1 if j < 4 else 2 if j < 16 else 3
		var grown := 1.0 if j < before else _span(e, 0.6 * (j - before) / (now - before), 0.6 * (j - before) / (now - before) + 0.4)
		tip += grown if j >= before else 0.0
		_storey(p, 54.0, 23.0, 1.0, j, Color(_ink(n, born, e), grown * alpha))
	return tip


# Tap 4 on: the outer tower is far taller than the view. Each tap the arrow fires an impulse into it and the
# whole column streams upward: storeys at the foot press down into fine strata (one more per tap) while fresh
# gold storeys surge up past the top edge, where the diagram fades them out.
const OUTER_PITCH := 3.0
const STRATA_CAP := 12

static func _outer_rising(p, n: int, e: float, from: Vector2) -> void:
	var top: float = (p.bounds.position.y - p.origin.y) / p.unit
	var strata := mini(n - 3, STRATA_CAP)
	var y := 23.0
	for i in range(strata):
		var fresh := i == strata - 1 and n - 3 <= STRATA_CAP
		var h := 0.42 * (e if fresh else 1.0)
		var ink := GRAY.lerp(EDGE, float(strata - 1 - i) / STRATA_CAP).lerp(WHITE, (1.0 - e) if fresh else 0.0)
		p.box(54.0 - SLAB_W * 0.5, y - h, SLAB_W, h, ink)
		y -= h + 0.18
	var floor_y := y - 0.2
	var per_tap := mini(1 + int(log(float(n - 2)) / log(2.0)), 4) # Storeys that stream past per tap.
	var slide := fmod(e * per_tap, 1.0) * OUTER_PITCH
	var pulse_y := lerpf(floor_y, top - 4.0, _span(e, 0.25, 1.0))
	var pulsing := e < 1.0
	for j in range(-1, 40):
		var bottom := floor_y - j * OUTER_PITCH - slide
		var cap := minf(bottom, floor_y) # The storey still emerging from the strata is cut at their top.
		var tall := cap - (bottom - OUTER_PITCH * 0.8)
		if tall <= 0.05:
			continue
		if bottom - OUTER_PITCH < top - OUTER_PITCH:
			break
		var rise := clampf((floor_y - bottom) / maxf(floor_y - top, 1.0), 0.0, 1.0)
		var w := SLAB_W * lerpf(1.0, 0.55, rise)
		var glow := clampf(1.0 - absf(bottom - OUTER_PITCH * 0.4 - pulse_y) / 3.0, 0.0, 1.0) if pulsing else 0.0
		var ink := GRAY.lerp(GOLD, rise).lerp(WHITE, glow * 0.8)
		_slab(p, 54.0, cap - tall * 0.5, w, tall, ink)
	var to := Vector2(54.0 - SLAB_W * 0.5 - 2.0, maxf(top + 4.0, 3.0))
	var flash := _bump(e, 0.0, 0.5) if pulsing else 0.0
	_arrow(p, from, to, EDGE.lerp(GOLD, flash))
	if pulsing and e < 0.35:
		var at := from.lerp(to, _span(e, 0.0, 0.35))
		p.disc(p.origin + at * p.unit, maxf(1.5, 0.7 * p.unit), WHITE)


static func _arrow(p, from: Vector2, to: Vector2, ink: Color) -> void:
	var dir := (to - from).normalized()
	var head := 2.2
	_line(p, from, to, ink)
	_line(p, to, to - dir.rotated(0.5) * head, ink)
	_line(p, to, to - dir.rotated(-0.5) * head, ink)


static func _line(p, a: Vector2, b: Vector2, ink: Color) -> void:
	p.line(p.origin + a * p.unit, p.origin + b * p.unit, ink, maxf(1.0, 0.4 * p.unit))
