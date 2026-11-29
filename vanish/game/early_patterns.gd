extends RefCounted
# Motifs for stages 3..13. Each is a pure function of (now, before, e): idle costs nothing, and every loop is bounded
# by the drawing area (or a small log/cube root of the step), never by the step itself.
# now = step; before = now - 1 while a tap animates (else now); e = 0..1 tap progress (1 when idle or reduced motion).

const Growth = preload("res://growth.gd")
const INK := Color("#d9c58b")
const DIM := Color("#988764")
const FILL := Color("#4b4130")
const SHADE := Color("#24201a")
const OUTLINE := Color("#625744")
const WHITE := Color("#e9e6dd")
const INT_MAX := 0x7fffffffffffffff
const GRID_PITCH := 12.0
const GRID_CELL := 9.0
const PRIME_BASES := [2, 325, 9375, 28178, 450775, 9780504, 1795265022]

static func draw(c: CanvasItem, key: String, now: int, before: int, e: float, a: Rect2) -> void:
	match key:
		"golomb": golomb(c, now, before, e, a)
		"wave": wave(c, now, before, e, a)
		"log_add": log_add(c, now, a)
		"triangular": triangular(c, now, before, e, a)
		"rule90": rule90(c, now, before, e, a)
		"primes": primes(c, now, a)
		"lattice_circle": lattice(c, now, before, e, a)
		"sandpile": sandpile(c, now, before, e, a)
		"square_partitions": squares(c, now, before, e, a)
		"partitions": ferrers(c, now, before, e, a)
		"plane_partitions": plane(c, now, before, e, a)
		_: return

static func _box(c: CanvasItem, x: float, y: float, w: float, h: float, color: Color) -> void:
	var left := roundf(x)
	var top := roundf(y)
	c.draw_rect(Rect2(left, top, maxf(1.0, roundf(x + w) - left), maxf(1.0, roundf(y + h) - top)), color)

static func _age_color(age: float, span: float) -> Color:
	return INK.lerp(DIM, clampf(age / span, 0.0, 1.0))

# The disc always fits the window; the pull-back is the sense of scale.
static func _lattice_pitch(r: int, a: Rect2) -> float:
	return minf(18.0, minf(a.size.x, a.size.y) * 0.46 / (float(r) + 0.6))

# Integer points of the disc, lit in the order the growing circle meets them. Each shell is one tap; older shells cool.
static func lattice(c: CanvasItem, now: int, before: int, e: float, a: Rect2) -> void:
	var r := mini(now, INT_MAX - 1) + 1
	var tapping := before < now
	var base := r - 1 if tapping else r # shell that is gold at rest before this tap
	var pitch := lerpf(_lattice_pitch(r - 1, a), _lattice_pitch(r, a), e) if tapping else _lattice_pitch(r, a)
	var sweep := float(r - 1) + e if tapping else float(r)
	var origin := a.get_center()
	var fade := e if tapping else 0.0
	if pitch < 3.2:
		# Too dense for single points: the disc is a solid, its newest shells are rings.
		c.draw_circle(origin, sweep * pitch, FILL, true, -1.0, true)
		for j in range(r, maxi(r - 8, 0), -1):
			var outer := minf(float(j), sweep)
			if outer <= j - 1:
				continue
			c.draw_arc(origin, (outer + j - 1) * 0.5 * pitch, 0, TAU, 128, _age_color(maxf(0.0, base - j + fade), 8.0),
				maxf(1.5, (outer - j + 1) * pitch), true)
		return
	var dot := clampf(pitch * 0.3, 0.7, 6.0)
	for x in range(-r, r + 1):
		var last_y := floori(sqrt(float(r * r - x * x)))
		for y in range(0, last_y + 1):
			var d := sqrt(float(x * x + y * y))
			if d > sweep:
				continue
			var color := _age_color(maxf(0.0, base - ceilf(d) + fade), 8.0)
			var size := dot
			if tapping and d > r - 1:
				var t := clampf((sweep - d) / 0.35, 0.0, 1.0)
				size = dot * (1.0 + 0.9 * sin(PI * t))
				color = WHITE.lerp(INK, clampf(t * 1.6, 0.0, 1.0))
			c.draw_circle(origin + Vector2(x, y) * pitch, size, color)
			if y > 0:
				c.draw_circle(origin + Vector2(x, -y) * pitch, size, color)

static func _sand_cell(n: int, a: Rect2) -> float:
	return clampf(a.size.x * 0.94 / (n + 2.0), 1.5, 14.0)

# n grains dropped on the origin settle by toppling (≥2 grains → one to each side). Stable pile: |x| ≤ n/2, and the
# origin is empty exactly when n is even. even → odd just fills the origin; odd → even splits and travels outward.
# The avalanche front sweeps out and back on every even tap, however wide the pile; the camera pulls back as it widens.
static func sandpile(c: CanvasItem, now: int, before: int, e: float, a: Rect2) -> void:
	var tapping := before < now
	var cs := lerpf(_sand_cell(before, a), _sand_cell(now, a), e) if tapping else _sand_cell(now, a)
	var hw := mini((now >> 1) + 1, floori(a.size.x * 0.5 / cs) + 1)
	var mid := a.get_center().x
	var ground := a.get_center().y + cs
	var drop := clampf(e / 0.2, 0.0, 1.0) if tapping else 1.0
	var cascade := tapping and now % 2 == 0
	var mv := 0
	var k := -1 # cascade round; -1 while the new grain is still falling
	if cascade:
		mv = (now >> 1) - 1
		if drop >= 1.0:
			var progress := clampf((e - 0.2) / 0.8, 0.0, 1.0)
			var end_round := 2 * mv + 1
			var visible := mini(mv, hw + 2)
			if visible == mv:
				k = floori(progress * end_round)
			elif progress < 0.5:
				k = floori(2.0 * progress * visible)
			else:
				# Sample the actual final return, skipping the distant part of the cascade.
				k = end_round - ceili(2.0 * (1.0 - progress) * visible)
	var gap := 1.0 if cs >= 4.0 else 0.0
	var ch := maxf(cs, 3.0) # a pile too wide for square cells stays a readable strip
	for x in range(-hw, hw + 1):
		var count := _stable(x, now)
		if cascade:
			count = _sand(x, k, mv) if k >= 0 else int(absi(x) <= mv)
		elif tapping and drop < 1.0:
			count = _stable(x, now - 1) # the grain has not landed yet
		var left := mid + x * cs - cs / 2.0
		var edge := _age_color(float((now >> 1) - absi(x)), 6.0)
		for g in range(count):
			_box(c, left, ground - (g + 1) * ch, cs - gap, ch - gap, (WHITE if g == 1 else INK) if count == 2 else edge)
	if tapping and drop < 1.0: # the falling grain
		var landing := ground - ((1 if now % 2 == 0 else 0) + 1) * ch
		_box(c, mid - cs / 2.0, lerpf(a.position.y, landing, drop * drop), cs - gap, ch - gap, WHITE)

static func _stable(x: int, n: int) -> int:
	return 1 if absi(x) <= n / 2 and (x != 0 or n % 2 == 1) else 0

# State after k parallel rounds of toppling the odd pile 2m+1 plus one extra grain on the origin (verified against a brute-force run).
static func _sand(x: int, k: int, m: int) -> int:
	var ax := absi(x)
	if k <= m:
		if ax <= k:
			return 2 if ((k - ax) & 1) == 0 else 0
		return 1 if ax <= m else 0
	var limit := 2 * m - k
	if ax <= limit:
		return 2 if ((k - ax) & 1) == 0 else 0
	if ax == limit + 1:
		return 0
	return 1 if ax <= m + 1 else 0

# A fixed-height tape. The holes separate cells; shade and a seam separate real runs.
static func golomb(c: CanvasItem, now: int, before: int, e: float, a: Rect2) -> void:
	var head := mini(now, INT_MAX - 4) + 1
	var cw := clampf(floorf(a.size.x / 12.0), 24.0, 44.0)
	var height := minf(54.0, a.size.y * 0.60)
	var slots := clampi(floori(a.size.x / cw), 1, 12)
	var hi := head + mini(3, slots - 1)
	var lo := maxi(1, hi - slots + 1)
	var x0 := a.get_center().x - slots * cw / 2.0
	var y := a.get_center().y - height * 0.5
	var hole := minf(cw * 0.085, height * 0.09)
	# Paper travels horizontally only when the head would leave its window.
	var scrolling := lo > 1 and before < now and e < 1.0
	var shift := (1.0 - e) if scrolling else 0.0
	var tape := Rect2(x0, y, slots * cw, height)
	var previous := Growth.golomb(lo - 1 if scrolling else lo)
	for relative in range(-1 if scrolling else 0, hi - lo + 1):
		var i := lo + relative
		var value := Growth.golomb(i)
		var x := x0 + (relative + shift) * cw
		var color := FILL if value & 1 else SHADE
		if i == head:
			color = INK
		elif i > head:
			color = color.darkened(0.35)
		var visible := Rect2(x, y, cw, height).intersection(tape)
		if visible.has_area():
			c.draw_rect(visible, color)
		if value != previous and x > tape.position.x and x < tape.end.x:
			c.draw_line(Vector2(x - 0.5, y - 2.0), Vector2(x - 0.5, y + height + 2.0), DIM, 1.0)
		previous = value

		var center := x + cw * 0.5
		if center - hole >= tape.position.x and center + hole <= tape.end.x:
			for row in [0.18, 0.82]:
				c.draw_circle(Vector2(center, y + height * row), hole, Color.BLACK, true, -1.0, true)

# The cursor follows one period of the actual increments.
static func wave(c: CanvasItem, now: int, before: int, e: float, a: Rect2) -> void:
	var count := Growth.WAVE.size()
	var span := minf(a.size.x * 0.84, 360.0)
	var unit := minf(a.size.y * 0.12, 20.0)
	var x0 := a.get_center().x - span * 0.5
	var baseline := a.get_center().y + unit * 3.0
	var tops := PackedVector2Array()
	for i in range(count):
		tops.append(Vector2(x0 + i * span / (count - 1), baseline - Growth.WAVE[i] * unit))
	var curve := PackedVector2Array([tops[0]])
	for i in range(1, count):
		for sample in range(1, 9):
			var t := sample / 8.0
			curve.append(Vector2(lerpf(tops[i - 1].x, tops[i].x, t), lerpf(tops[i - 1].y, tops[i].y, smoothstep(0.0, 1.0, t))))
	c.draw_polyline(curve, DIM, 1.5, true)
	for point in tops:
		c.draw_circle(point, 2.1, DIM, true, -1.0, true)
	if now == 0:
		return
	var applied := (now - 1) % count
	var point := tops[applied]
	var cursor := point
	var cursor_ink := INK
	if before < now and before > 0:
		var previous := (before - 1) % count
		if applied > previous:
			cursor = Vector2(lerpf(tops[previous].x, point.x, e), lerpf(tops[previous].y, point.y, smoothstep(0.0, 1.0, e)))
		else:
			# An eight-term period wraps to the first onscreen sample.
			var on_old_side := e < 0.5
			cursor = tops[previous] if on_old_side else point
			cursor_ink.a = absf(2.0 * e - 1.0)
	elif before == 0 and before < now:
		cursor_ink.a = e
	c.draw_circle(cursor, minf(4.0, a.size.y * 0.16), cursor_ink, true, -1.0, true)

# The number being added is the binary length of the step. Bits show it as a counter; the bars show how slowly it climbs.
static func log_add(c: CanvasItem, now: int, a: Rect2) -> void:
	var bits := maxi(1, Growth._bit_length(now))
	var cs := minf(a.size.x / (bits + 2.0), 26.0)
	var flipped := now ^ (now - 1) if now > 0 else 0
	var x0 := a.get_center().x - bits * cs / 2.0
	var y := a.end.y - cs
	for b in range(bits):
		var bit := bits - 1 - b
		var on := (now >> bit) & 1 == 1
		var flip := (flipped >> bit) & 1 == 1
		var side := maxf(1.0, cs - 1.0)
		var x := x0 + b * cs
		if on:
			_box(c, x, y, side, side, INK if flip else DIM)
		else:
			c.draw_rect(Rect2(roundf(x), roundf(y), side, side), INK if flip else OUTLINE, false, 1.0)
	var room := y - 6.0 - a.position.y
	if room < 8.0 or now < 1:
		return
	var unit := minf(room / bits, 10.0)
	var bw := 5.0
	var count := mini(now, int(a.size.x / bw) - 2)
	for i in range(count):
		var step := now - count + 1 + i
		var len := Growth._bit_length(step)
		var h := len * unit
		var jump := step == now or len != Growth._bit_length(step - 1)
		_box(c, a.get_center().x - count * bw / 2.0 + i * bw, y - 5.0 - h, bw - 1.0, h, INK if jump else DIM)

# Keep the seed anchored until the tracked row enters the upper quarter.
# Subtract row indices before converting to screen coordinates.
static func _grid_front(a: Rect2, row: int, previous_row: int, motion: float) -> float:
	# Leave room above the leading row once the camera starts following.
	var capacity := maxi(0, floori(0.75 * a.size.y / GRID_PITCH) - 1)
	var scroll := maxi(0, row - capacity)
	var previous_scroll := maxi(0, previous_row - capacity)
	var visible_index := float(row - scroll) + float(scroll - previous_scroll) * (1.0 - motion)
	return a.end.y - (visible_index + 1.0) * GRID_PITCH

static func _grid_square(c: CanvasItem, a: Rect2, x: float, y: float, ink: Color) -> void:
	var block := Rect2(roundf(x - GRID_CELL * 0.5), roundf(y), GRID_CELL, GRID_CELL).intersection(a)
	if block.has_area():
		c.draw_rect(block, ink)

# Fill each new row from its middle outwards. Earlier rows share the seed's
# horizontal axis even when the newest cell is beyond the screen.
static func triangular(c: CanvasItem, now: int, before: int, e: float, a: Rect2) -> void:
	if now == 0:
		return
	var completed := _tri_root(now)
	var remaining := now - _tri(completed)
	var latest_row := completed if remaining == 0 else completed + 1
	var placed := latest_row if remaining == 0 else remaining
	var active := before < now
	var previous_row := latest_row - 1 if placed == 1 and latest_row > 1 else latest_row
	var camera_e := smoothstep(0.35, 1.0, e) if active else 1.0
	var front := _grid_front(a, latest_row - 1, previous_row - 1, camera_e)
	var center := a.get_center().x
	var reach := mini(latest_row - 1, floori((a.end.y - front) / GRID_PITCH))
	var burst := active and remaining == 0
	var release := smoothstep(0.22, 0.44, e) * (1.0 - smoothstep(0.72, 1.0, e)) if burst else 0.0
	var wave := lerpf(-0.20, 1.20, smoothstep(0.20, 0.90, e))
	var extent := maxi(1, mini(latest_row - 1, floori(a.size.y / GRID_PITCH) - 1))
	for offset in range(reach, -1, -1):
		var row := latest_row - offset
		var length := row if offset > 0 else placed
		var y := front + offset * GRID_PITCH
		# The bonus counts the whole completed triangle. Sweep its existing
		# rows from the finishing row toward the original point.
		var pulse := 1.0 - smoothstep(0.0, 0.32, absf(float(offset) / extent - wave))
		var impulse := release * maxf(0.30, pulse)
		var left := center - float(row - 1) * GRID_PITCH * 0.5
		var first := maxi(0, floori((a.position.x - left) / GRID_PITCH))
		var last := mini(row - 1, ceili((a.end.x - left) / GRID_PITCH))
		for col in range(first, last + 1):
			var delta := col - ((row - 1) >> 1)
			var ordinal := 2 * absi(delta) - int(delta > 0)
			if ordinal >= length:
				continue
			var x := left + col * GRID_PITCH
			var ink := DIM.lerp(WHITE, impulse)
			if offset == 0 and ordinal == placed - 1 and active:
				ink.a = smoothstep(0.0, 0.5, e)
			_grid_square(c, a, x, y, ink)
	if release > 0.05:
		var y := front + GRID_CELL * 0.5
		var half_row := float(latest_row - 1) * GRID_PITCH * 0.5
		var middle_cell := center - (GRID_PITCH * 0.5 if latest_row % 2 == 0 else 0.0)
		_triangle_spark(c, a, Vector2(middle_cell, y), Vector2.UP, e, release)
		for side: int in [-1, 1]:
			_triangle_spark(c, a, Vector2(center + side * half_row, y), Vector2(side * 0.88, -0.47), e, release)
			if latest_row > 1:
				var lower_edge := center + side * (half_row - GRID_PITCH * 0.5)
				_triangle_spark(c, a, Vector2(lower_edge, y + GRID_PITCH), Vector2(side * 0.88, 0.47), e, release)

static func _triangle_spark(c: CanvasItem, a: Rect2, source: Vector2, direction: Vector2, e: float, release: float) -> void:
	var travel := smoothstep(0.18, 0.95, e)
	var tip := source + direction * (GRID_CELL * 0.72 + 15.0 * travel)
	var tail := tip + direction * (GRID_CELL + 2.0 * travel)
	var inset := a.grow(-1.0)
	if a.has_point(source) and inset.has_point(tip) and inset.has_point(tail):
		c.draw_line(tip, tail, Color(WHITE, release * 0.87), 1.8, true)

# Row r = h + s, where h is its highest set bit. Its lit indices are the
# bit-subsets of r. The two nearest the symmetry axis are s and h, at
# columns ±(h-s). If both miss the central band, h-1 is the last row that
# reached it. This skips an arbitrarily deep empty region without scanning.
static func _rule90_focus(row: int, half_band: int) -> int:
	if row == 0:
		return 0
	var h := 1 << (Growth._bit_length(row) - 1)
	return row if h - (row - h) <= half_band else h - 1

static func rule90(c: CanvasItem, now: int, before: int, e: float, a: Rect2) -> void:
	var half_view := ceili(a.size.x * 0.5 / GRID_PITCH)
	var half_band := maxi(1, half_view >> 1)
	var focus := _rule90_focus(now, half_band)
	var prior := _rule90_focus(before, half_band)
	# Across a sparse gap, jump directly to real geometry instead of
	# interpolating the camera through thousands of empty generations.
	if focus - prior > 1:
		prior = focus
	var active := before < now
	var front := _grid_front(a, focus, prior, smoothstep(0.35, 1.0, e) if active else 1.0)
	var above := mini(now - focus, maxi(0, ceili((front + GRID_CELL - a.position.y) / GRID_PITCH)))
	var below := mini(focus, maxi(0, floori((a.end.y - front) / GRID_PITCH)))
	var mid := a.get_center().x
	for offset in range(-above, below + 1):
		var row := focus - offset
		var y := front + offset * GRID_PITCH
		var ink := INK
		if row == now and active:
			ink.a = smoothstep(0.0, 0.65, e)
		# Compute j = (row + column)/2 without overflowing at INT64_MAX.
		var first := -half_view + ((row ^ half_view) & 1)
		for column in range(first, half_view + 1, 2):
			var j := (row >> 1) + ((column + (row & 1)) >> 1)
			if j >= 0 and j <= row and (row & j) == j:
				_grid_square(c, a, mid + column * GRID_PITCH, y, ink)

# The step grid: primes are the full bright cells (each adds its own number), other steps are small notes.
static func primes(c: CanvasItem, now: int, a: Rect2) -> void:
	var p := clampf(floorf(a.size.x / 16.0), 8.0, 20.0)
	var cols := clampi(int(a.size.x / p), 6, 16)
	var rows := clampi(int(a.size.y / p), 2, 8)
	var per := cols * rows
	var page := (maxi(now, 1) - 1) / per
	var first := page * per + 1
	var shown := mini(per, now - first + 1)
	var x0 := a.get_center().x - cols * p / 2.0
	var y0 := a.position.y + (a.size.y - rows * p) / 2.0
	for q in range(per):
		var at := Vector2(x0 + q % cols * p, y0 + q / cols * p)
		if q >= shown:
			c.draw_rect(Rect2(roundf(at.x + p / 2.0 - 1), roundf(at.y + p / 2.0 - 1), 1, 1), FILL)
			continue
		var i := first + q
		var prime := _prime(i)
		var current := i == now
		var side := p - 1.0 if prime else maxf(2.0, floorf(p / 3.0))
		_box(c, at.x + (p - 1.0 - side) / 2.0, at.y + (p - 1.0 - side) / 2.0, side, side, (WHITE if current and prime else INK) if prime else (INK if current else DIM))


static func _prime(n: int) -> bool:
	if n < 2:
		return false
	for small: int in [2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37]:
		if n % small == 0:
			return n == small
	var odd := n - 1
	var shifts := 0
	while (odd & 1) == 0:
		odd >>= 1
		shifts += 1
	# These seven Miller–Rabin bases decide primality for all 64-bit integers.
	for base: int in PRIME_BASES:
		if base % n == 0:
			continue
		var witness := _mod_pow(base % n, odd, n)
		if witness == 1 or witness == n - 1:
			continue
		for i in range(1, shifts):
			witness = _mod_product(witness, witness, n)
			if witness == n - 1:
				break
		if witness != n - 1:
			return false
	return true

static func _mod_pow(base: int, exponent: int, modulus: int) -> int:
	var result := 1
	while exponent > 0:
		if exponent & 1:
			result = _mod_product(result, base, modulus)
		exponent >>= 1
		if exponent > 0:
			base = _mod_product(base, base, modulus)
	return result

static func _mod_product(a: int, b: int, modulus: int) -> int:
	if modulus <= 3037000499:
		return a * b % modulus
	var result := 0
	while b > 0:
		if b & 1:
			result = result - (modulus - a) if result >= modulus - a else result + a
		b >>= 1
		a = a - (modulus - a) if a >= modulus - a else a + a
	return result

static func _tri(n: int) -> int:
	return (n / 2) * (n + 1) if n % 2 == 0 else n * ((n + 1) / 2)

static func _tri_root(s: int) -> int:
	var k := mini(4294967295, int((sqrt(8.0 * s + 1.0) - 1.0) / 2.0))
	while _tri(k) > s:
		k -= 1
	while k < 4294967295 and _tri(k + 1) <= s:
		k += 1
	return k

# p(0..m) as floats by Euler's pentagonal recurrence (exact below 2^53, far beyond what is drawn).
static func _p_table(m: int) -> PackedFloat64Array:
	var p := PackedFloat64Array()
	p.resize(m + 1)
	p[0] = 1.0
	for j in range(1, m + 1):
		var total := 0.0
		var k := 1
		while k * (3 * k - 1) / 2 <= j:
			var sign := 1.0 if k % 2 == 1 else -1.0
			total += sign * p[j - k * (3 * k - 1) / 2]
			if k * (3 * k + 1) / 2 <= j:
				total += sign * p[j - k * (3 * k + 1) / 2]
			k += 1
		p[j] = total
	return p

# ln p(j): exact while the table reaches, Hardy–Ramanujan beyond.
static func _p_ln(p: PackedFloat64Array, j: int) -> float:
	if j < p.size():
		return log(p[j])
	return PI * sqrt(2.0 * j / 3.0) - log(4.0 * j * sqrt(3.0))

static func _spiral(i: int) -> Vector2:
	if i == 0:
		return Vector2.ZERO
	var k := ceili((sqrt(float(i + 1)) - 1.0) / 2.0)
	while (2 * k + 1) * (2 * k + 1) <= i:
		k += 1
	while k > 1 and (2 * k - 1) * (2 * k - 1) > i:
		k -= 1
	var t := i - (2 * k - 1) * (2 * k - 1)
	var side := 2 * k
	var pos := t % side
	match t / side:
		0: return Vector2(k, -k + 1 + pos)
		1: return Vector2(k - 1 - pos, k)
		2: return Vector2(-k, k - 1 - pos)
		_: return Vector2(-k + 1 + pos, -k)

static func _part_cell(count: float, a: Rect2) -> float:
	return minf(10.0, a.size.y * 0.92 / (sqrt(count) + 1.0))

# Every partition of s is one dot. The partitions that contain a 1 are exactly the partitions of s-1 with a 1 added, so
# the last whole becomes the core of the next and only the genuinely new partitions are added around it.
static func ferrers(c: CanvasItem, now: int, before: int, e: float, a: Rect2) -> void:
	var s := mini(now, INT_MAX - 3) + 3
	var tapping := before < now
	var base := s - 1 if tapping else s
	var fade := e if tapping else 0.0
	var p := _p_table(mini(s, 120))
	var origin := a.get_center()
	var count := p[s] if s < p.size() else exp(_p_ln(p, s))
	var previous := p[s - 1] if s - 1 < p.size() else exp(_p_ln(p, s - 1))
	var g := lerpf(_part_cell(previous, a), _part_cell(count, a), e) if tapping else _part_cell(count, a)
	if g >= 3.0:
		var generation := 0
		var gap := 1.0 if g >= 4.0 else 0.0
		for i in int(count):
			while generation < s and float(i) >= p[generation]:
				generation += 1
			var color := _age_color(maxf(0.0, base - generation + fade), 6.0)
			var half := (g - gap) * 0.5
			if tapping and i >= int(previous):
				var t := clampf((e - 0.1) / 0.6, 0.0, 1.0)
				half *= 0.4 + 0.6 * t + 0.6 * sin(PI * t)
				color = WHITE.lerp(INK, t)
			var at := origin + _spiral(i) * g
			c.draw_rect(Rect2(at - Vector2.ONE * half, Vector2.ONE * half * 2.0), color)
		return
	# Too many for dots: nested squares whose areas are the partition counts of the last few sizes.
	var reference := lerpf(_p_ln(p, s - 1), _p_ln(p, s), e) if tapping else _p_ln(p, s)
	var side := a.size.y * 0.92
	for j in range(s, maxi(s - 8, 1) - 1, -1):
		var half := side * 0.5 * exp((_p_ln(p, j) - reference) * 0.5)
		var color := _age_color(maxf(0.0, base - j + fade), 8.0)
		if j == s and tapping:
			color.a = e
		c.draw_rect(Rect2(origin - Vector2.ONE * half, Vector2.ONE * half * 2.0), color)

static func _sq_sides(blocks: int) -> Array[int]:
	var sides: Array[int] = []
	var rest := maxi(0, blocks)
	while rest > 0:
		var side := int(sqrt(float(rest)))
		while side * side > rest:
			side -= 1
		while (side + 1) * (side + 1) <= rest:
			side += 1
		sides.append(side)
		rest -= side * side
	return sides

static func _sq_width(sides: Array[int]) -> float:
	var total := float(sides.size() - 1)
	for side in sides:
		total += side
	return total

# Which square holds block i.
static func _sq_owner(sides: Array[int], i: int) -> int:
	var rest := i
	for index in sides.size():
		rest -= sides[index] * sides[index]
		if rest < 0:
			return index
	return sides.size()

static func _sq_unit(sides: Array[int], a: Rect2) -> float:
	return clampf(minf(a.size.x * 0.94 / _sq_width(sides), a.size.y * 0.9 / sides[0]), 0.05, 14.0)

# Top-left of every block. Each square is filled in L-shaped shells, so a square that gets bigger keeps its old blocks put.
static func _sq_points(sides: Array[int], u: float, a: Rect2) -> PackedVector2Array:
	var points := PackedVector2Array()
	var x := a.get_center().x - _sq_width(sides) * u * 0.5
	var bottom := a.get_center().y + sides[0] * u * 0.5
	for side in sides:
		for t in side * side:
			var m := floori(sqrt(float(t)))
			var q := t - m * m
			var col := q if q <= m else m
			var row := m if q <= m else 2 * m - q
			points.append(Vector2(x + col * u, bottom - (row + 1) * u))
		x += (side + 1) * u
	return points

# Blocks are repacked into the biggest squares that fit (1, 4, 9, …). One new block drops in per tap; whenever the greedy
# packing changes, the very same blocks fly to their new squares.
static func squares(c: CanvasItem, now: int, before: int, e: float, a: Rect2) -> void:
	var blocks := Growth.square_partition_size(now)
	var tapping := before < now
	var sides := _sq_sides(blocks)
	var u := _sq_unit(sides, a)
	var previous_sides := _sq_sides(blocks - 1) if tapping else sides
	if tapping:
		u = lerpf(_sq_unit(previous_sides, a), u, e)
	if u < 2.5 or blocks > 6000:
		# Squares as solids once single blocks are only a few pixels.
		var x := a.get_center().x - _sq_width(sides) * u * 0.5
		var bottom := a.get_center().y + sides[0] * u * 0.5
		for index in sides.size():
			c.draw_rect(Rect2(x, bottom - sides[index] * u, sides[index] * u, sides[index] * u), DIM if index == 0 else INK)
			x += (sides[index] + 1) * u
		return
	var here := _sq_points(sides, u, a)
	var there := _sq_points(previous_sides, u, a) if tapping else here
	var edge := maxf(1.0, u - (1.0 if u >= 4.0 else 0.0))
	for i in here.size():
		var at := here[i]
		var color := DIM.lerp(INK, clampf((i - (blocks - 19)) / 18.0, 0.0, 1.0))
		if tapping and i >= there.size():
			at.y -= (1.0 - e) * 6.0 * u
			color = Color(WHITE, clampf(e * 3.0, 0.0, 1.0))
		elif tapping:
			at = there[i].lerp(here[i], e)
			if _sq_owner(sides, i) != _sq_owner(previous_sides, i):
				color = color.lerp(WHITE, 0.7 * sin(PI * e))
		c.draw_rect(Rect2(at, Vector2(edge, edge)), color)

static func _plane_d(s: int) -> int:
	var d := floori(pow(6.0 * s, 1.0 / 3.0))
	while _tetra(d) < 0 or _tetra(d) > s:
		d -= 1
	while _tetra(d + 1) >= 0 and _tetra(d + 1) <= s:
		d += 1
	return d

static func _plane_span(s: int, short_side: float) -> int:
	return mini(_plane_d(s), clampi(floori(short_side / 5.0) - 1, 1, 20))

# Cubes are added in order of i+j+k (every prefix is a valid plane partition: heights never rise along either axis).
# The newest cube drops onto its column.
static func plane(c: CanvasItem, now: int, before: int, e: float, a: Rect2) -> void:
	var s := mini(now, INT_MAX - 3) + 3
	var tapping := before < now
	var d := _plane_d(s)
	var rem := s - _tetra(d)

	# Keep the origin and last full-view scale when the lower layers fall out of view.
	var short_side := minf(a.size.x, a.size.y)
	var span := _plane_span(s, short_side)
	var u := short_side / (2.0 * span + 6.0)
	if tapping:
		u = lerpf(short_side / (2.0 * _plane_span(s - 1, short_side) + 6.0), u, e)
	u = minf(14.0, u)
	var v := u * 0.7
	var origin := a.get_center()
	# Above the horizontal cut at d - span, the column height is span - i - j.
	for sum in range(span + 1):
		for i in range(sum + 1):
			var j := sum - i
			var ordinal := _diagonal_start(d, i) + j
			var fresh := ordinal < rem
			var newest := ordinal == rem - 1 if rem > 0 else i == d - 1 and j == 0
			var z := float(span - sum + int(fresh))
			if z <= 0.0:
				continue
			var face := WHITE if newest else (INK if fresh else DIM)
			if newest and tapping:
				var lift := (1.0 - e) * 4.0
				_plane_prism(c, origin, u, v, i, j, 0.0, z - 1.0, DIM)
				_plane_prism(c, origin, u, v, i, j, z - 1.0 + lift, z + lift, face, clampf(e * 3.0, 0.0, 1.0))
			else:
				_plane_prism(c, origin, u, v, i, j, 0.0, z, face)

static func _plane_prism(c: CanvasItem, origin: Vector2, u: float, v: float, i: int, j: int, z_bottom: float, z_top: float, face: Color, alpha := 1.0) -> void:
	if z_top <= z_bottom:
		return
	var top := _iso(origin, u, v, i, j, z_top)
	var right := _iso(origin, u, v, i + 1, j, z_top)
	var front := _iso(origin, u, v, i + 1, j + 1, z_top)
	var left := _iso(origin, u, v, i, j + 1, z_top)
	var drop := Vector2(0, (z_top - z_bottom) * v)
	c.draw_colored_polygon(PackedVector2Array([left, front, front + drop, left + drop]), Color(OUTLINE, alpha))
	c.draw_colored_polygon(PackedVector2Array([right, front, front + drop, right + drop]), Color(FILL, alpha))
	c.draw_colored_polygon(PackedVector2Array([top, right, front, left]), Color(face, alpha))
	c.draw_polyline(PackedVector2Array([top, right, front, left, top]), Color(SHADE, alpha), 1.0, true)

static func _diagonal_start(d: int, i: int) -> int:
	return i * (d + 1) - _tri(i - 1)

static func _tetra(n: int) -> int:
	# Divide before multiplying. A saturated bound lets the inverse bracket int64 values.
	var a := n
	var b := n + 1
	var c := n + 2
	if a % 2 == 0:
		a /= 2
	else:
		b /= 2
	if a % 3 == 0:
		a /= 3
	elif b % 3 == 0:
		b /= 3
	else:
		c /= 3
	var pair := a * b
	return -1 if pair > INT_MAX / c else pair * c

static func _iso(origin: Vector2, u: float, v: float, i: int, j: int, z: float) -> Vector2:
	return origin + Vector2((i - j) * u, (i + j) * u * 0.5 - z * v)
