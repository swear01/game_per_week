extends RefCounted
# Stages 24-28: a chain of power towers receding to a vanishing point. Each tower's height is
# set by the next, smaller tower behind it, so the number of arrows is the number of towers in
# the chain (3..6 for stages 24-27). 24-27: a tap gives the front tower a new storey (the old
# ones shrink up into its exponent) and sends a gold pulse back along the chain; each tower
# behind lights as it passes and gains a storey (up to BACK_EXTRA). 28: a tap adds one more tower at the front and the whole
# chain recedes one step, with the same pulse. No frames, no text. `p` is large_patterns.gd's Diagram.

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
const INNER := 4 # Storeys of a tower behind the front one.
const BACK_EXTRA := 4 # Storeys the towers behind gain from taps, one per tap.


static func tap_ms(key: String) -> float:
	return 260.0 if key == "variable_arrows" else 300.0


static func draw(p, key: String, n: int, e: float) -> void:
	if key == "variable_arrows":
		_chain(p, n + 2, n, e, true)
	else:
		_chain(p, KEYS.find(key) + 3, n, e, false)


# Ink of material born at tap t: newest is gold, older fades, every fifth tap leaves a pale mark.
static func _ink(n: int, t: int, e: float) -> Color:
	t = maxi(t, 0)
	var age := 0.0 if t >= n else float(n - t) - 1.0 + e
	var ink := GOLD.lerp(EDGE, clampf(age / 5.0, 0.0, 1.0))
	if t > 0 and t % 5 == 0:
		ink = ink.lerp(WHITE, 0.5 * (1.0 - clampf(age / 8.0, 0.0, 1.0)))
	return ink


# `towers` towers in perspective, front one first. `grow`: stage 28, where a tap adds a tower.
static func _chain(p, towers: int, n: int, e: float, grow: bool) -> void:
	var t := e if n > 0 else 1.0
	var half: float = p.bounds.size.x / p.unit * 0.5 # Half the drawing width in grid units (the grid itself is only 72 wide).
	var front_x: float = 36.0 - half + 9.0
	var vp_x: float = 36.0 + half - 3.0
	for j in range(mini(towers, TOWERS_CAP) - 1, -1, -1): # Back to front.
		var z := float(j)
		if grow and j > 0:
			z = float(j - 1) + t # Tower j-1 of the old chain, one step further back after the tap.
		var q := pow(RECEDE, z)
		var cx: float = vp_x + (front_x - vp_x) * q
		var base := VP_Y + (GROUND - VP_Y) * q
		var fade := clampf(1.0 - z / TOWERS_CAP, 0.0, 1.0)
		# A tap's pulse runs from the front tower back to the vanishing point, one tower per step.
		var reach := e * (mini(towers, TOWERS_CAP) + 1) - j if n > 0 else 0.0
		var bump := clampf(1.0 - absf(reach) / 1.5, 0.0, 1.0) if j > 0 and n > 0 else 0.0
		if grow:
			var born := n - j
			var ink := Color(_ink(n, born, e).lerp(GOLD, bump * 0.7), (t if j == 0 else 1.0) * fade)
			_pagoda(p, cx, base, 1.25 * q, INNER + 1, 0.0, func(_u): return ink)
		elif j == 0:
			_front(p, cx, base, 1.25 * q, n, e)
		else:
			# Back towers gain a storey per tap (up to BACK_EXTRA), fading in as the pulse arrives.
			var extra := mini(n, BACK_EXTRA)
			var last := INNER + extra - 1
			var arrive := clampf(reach, 0.0, 1.0) if n > 0 and n <= BACK_EXTRA else 1.0
			var rest := Color(GRAY.lerp(EDGE, clampf(z / 5.0, 0.0, 1.0)), fade)
			var lit := rest.lerp(GOLD, bump * 0.7)
			var ink := func(u): return Color(lit, lit.a * (arrive if u == last else 1.0))
			_pagoda(p, cx, base, 1.25 * q, INNER + extra, 0.0, ink)


# The front tower of stages 24-27: n+2 storeys. A tap adds a full-size base and the old tower
# shrinks one step up into its exponent.
static func _front(p, cx: float, base: float, s: float, n: int, e: float) -> void:
	if n == 0:
		_pagoda(p, cx, base, s, 2, 0.0, func(u): return _ink(0, -u, 1.0))
		return
	_pagoda(p, cx, base, s, mini(n + 1, STOREYS_CAP), e, func(u): return _ink(n, n - 1 - u, e))
	_pagoda(p, cx, base, s, 1, 0.0, func(_u): return Color(_ink(n, n, e), e))


# Storeys u = 0.. of a tower, each SHRINK times smaller than the one below; `shift` slides them up.
static func _pagoda(p, cx: float, base: float, s: float, count: int, shift: float, ink: Callable) -> void:
	for u in range(count):
		var v := u + shift
		var k := pow(SHRINK, v)
		var w := SLAB_W * k * s
		if w < 0.3:
			break
		var lift := SLAB_H * (1.0 + SHRINK) * 0.5 * (1.0 - k) / (1.0 - SHRINK) * s
		var h := SLAB_H * 0.78 * s * k
		var cy := base - SLAB_H * 0.78 * s * 0.5 - lift
		var gap := w * 0.04
		var c: Color = ink.call(u)
		p.box(cx - w * 0.5, cy - h * 0.5, w * 0.5 - gap, h, c)
		p.box(cx + gap, cy - h * 0.5, w * 0.5 - gap, h, c)
