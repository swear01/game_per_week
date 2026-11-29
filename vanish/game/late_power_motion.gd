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


static func _bars(p, x: float, floor_y: float, amount: int, ink: Color) -> void:
	for i in range(amount):
		p.box(x, floor_y - (i + 1) * 2, 5, 1, ink)


# Every tap starts from exactly the picture the previous tap left, so a tap
# that interrupts the 5 Hz clicks never clears the stage.

static func _units(p, x: float, y: float, amount: int, ink: Color) -> void:
	for i in range(amount):
		p.box(x + i * 3, y, 2, 2, ink)


static func _side(n: int) -> int:
	return 0 if n <= 0 else [2, 4, 5][mini(n - 1, 2)] # Five cells are only a sample of a larger side.


# v -> v²: the previous square becomes the new pile of lines, then v copies of
# those lines rise into columns of the next square.
static func _square(p, n: int, e: float) -> void:
	if n == 0:
		_bars(p, 34, 16, 2, GOLD)
		return
	var side := _side(n)
	var prior := _side(n - 1)
	var a := _span(e, 0.0, 0.35)
	var flash := _bump(e, 0.0, 0.6)
	if n == 1:
		for i in range(2):
			p.box(lerpf(34, 15, a), lerpf(16, 18, a) - (i + 1) * 2, 5, 1, GOLD.lerp(GRAY, a))
	else:
		for i in range(side):
			p.box(15, 18 - (i + 1) * 2, 5, 1, Color(GRAY.lerp(GOLD, flash), 1.0 if i < prior else a))
	p.arrow(25, 12, 10, Color(GOLD, a if n == 1 else 1.0))
	for column in range(side):
		var t := _span(e, 0.2 + column * 0.4 / side, 0.6 + column * 0.4 / side)
		for row in range(side):
			var final_ink := GRAY
			var x := 46 + column * 3
			if row < prior and column < prior:
				p.box(x, 5 + row * 3, 2, 2, Color(final_ink.lerp(GOLD, sin(PI * t)), lerpf(lerpf(1.0, 0.3, a), 1.0, t)))
			else:
				p.box(x, 5 + row * 3 + (1.0 - t) * 3, 2, 2, Color(GOLD.lerp(final_ink, t), t))


# v -> v^(n+1): one more copy of the old value joins the product.
static func _growing_power(p, n: int, e: float) -> void:
	if n == 0: # One copy of the value: the first tap adds a second beside it.
		p.box(8, 10, 5, 7, GOLD)
		p.arrow(43, 12, 7)
		p.box(53, 10, 7, 9, GRAY)
		return
	var copies := mini(n, 4) + 1
	var scroll := n > 4 # Five copies are a window onto a longer product.
	var old := copies if scroll else copies - 1
	for i in range(old):
		var slot := float(i) - (e if scroll else 0.0)
		var ink := GOLD.lerp(GRAY, e) if i == old - 1 else GRAY
		p.box(8 + slot * 6, 10, 5, 7, Color(ink, 1.0 - e if scroll and i == 0 else 1.0))
	var start := copies - 1.0 if not scroll else copies - 0.0
	p.box(8 + lerpf(start - (1.0 if not scroll else 0.0), copies - 1.0, e) * 6, 10, 5, 7, Color(GOLD, 1.0 if not scroll else e))
	p.arrow(43, 12, 7)
	p.box(53, 10, 7, 9, GRAY)


# One tower band: a trapezoid slab, wider toward the base.
static func _band(p, cx: float, y: float, width: float, ink: Color, alpha := 1.0) -> void:
	p.box(cx - width * 0.5, y, width, 1, Color(ink, alpha))
	p.box(cx - width * 0.5, y + 1, width, 1, Color(SHADE, alpha * alpha))


static func _width(i: float) -> float:
	return maxf(4.0, 12.0 - i)


# `fresh` new bands join under `old` existing ones, which rise to make room. Bands
# pushed past `cap` leave the view, so a taller-than-view tower stays honest.
static func _rise(p, cx: float, floor_y: float, old: int, fresh: int, e: float, cap: int) -> void:
	for i in range(old + fresh - 1, -1, -1):
		var y := floor_y - 2.0 * (i + 1) + (1.0 - e) * 2.0 * fresh
		var gone := 1.0 - e if i >= cap else 1.0
		if i >= cap and e >= 1.0:
			continue
		if i < fresh:
			_band(p, cx, y, _width(i), GOLD if i == 0 else GRAY, e)
		else:
			var j := i - fresh
			_band(p, cx, y, lerpf(_width(j), _width(i), e), GOLD.lerp(GRAY, e) if j == 0 else GRAY, gone)


static func _tower(p, n: int, e: float) -> void:
	_rise(p, 36, 20, mini(n, 8), 1, e if n > 0 else 1.0, 8)


static func _copy(p, cx: float, floor_y: float, bands: int, ink: Color, alpha := 1.0) -> void:
	for i in range(bands):
		_band(p, cx, floor_y - 2 * (i + 1), _width(i), ink, alpha)


# Height h -> 2h: the old tower is the previous result; two copies of it stack up
# on the right. While four bands already stand for any taller tower, the right
# tower stays and only its top copy is replaced by a newly arriving one.
static func _tower_double(p, n: int, e: float) -> void:
	if n == 0:
		_copy(p, 36, 20, 1, GOLD)
		return
	var bands := mini(1 << mini(n - 1, 2), 4)
	var prior := mini(1 << mini(maxi(n - 2, 0), 2), 4)
	var a := _span(e, 0.0, 0.3)
	var bottom := _span(e, 0.3, 0.65)
	var top := _span(e, 0.5, 1.0)
	p.arrow(29, 12, 15, Color(GOLD, a if n == 1 else 1.0))
	if n == 1:
		_copy(p, lerpf(36, 19, a), 20, 1, GOLD.lerp(GRAY, a))
	elif bands > prior: # The previous result slides over and becomes the old tower.
		_copy(p, 19, 20, prior, GRAY, 1.0 - a)
		var cx := lerpf(54, 19, a)
		_copy(p, cx, 20, prior, GRAY)
		_copy(p, cx, 20 - 2 * prior, prior, GOLD.lerp(GRAY, a))
	else:
		_copy(p, 19, 20, bands, GRAY)
		_copy(p, 54, 20, bands, GRAY)
		_copy(p, 54, 20 - 2 * bands, bands, GOLD, 1.0 - top)
	if bottom > 0.0 and bands > prior:
		_copy(p, lerpf(19, 54, bottom), 20, bands, GRAY)
	if top > 0.0:
		_copy(p, lerpf(19, 54, top), lerpf(20, 20 - 2 * bands, top), bands, GOLD)


# Inner height +1; the outer tower is as tall as the inner value, so it gains
# bands too. Past the view it only pushes its top out of sight.
static func _tower_in_tower(p, n: int, e: float) -> void:
	_rise(p, 17, 20, mini(n, 8), 1, e if n > 0 else 1.0, 8)
	p.stroke(Vector2(24, 13), Vector2(35, 13), GOLD)
	p.stroke(Vector2(35, 13), Vector2(35, 6), GOLD)
	p.arrow(35, 6, 12)
	var heights := [0, 2, 4, 10] # Ten bands fill the view: taller than it.
	var now: int = heights[mini(n + 1, 3)]
	var before: int = heights[mini(n, 3)]
	var fresh := maxi(now - before, 1) if n > 0 else 2
	_rise(p, 55, 20, before, fresh, e if n > 0 else 1.0, 10)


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
