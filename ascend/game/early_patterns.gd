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
		"log_add": log_add(c, now, before, e, a)
		"triangular": triangular(c, now, before, e, a)
		"rule90": rule90(c, now, before, e, a)
		"primes": primes(c, now, before, e, a)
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

# Space-time picture of the pile: every tap is a row, newest at the bottom, the whole triangle zoomed to fit the area.
# Row t is the stable pile after t grains: |x| <= t/2, with the origin empty exactly when t is even. The bottom row is
# live: on an even tap its cells show the avalanche (white = two grains) sweeping out to the edge and back.
# Returns cell width, history row height, live row height and the top of the picture.
static func _sand_fit(n: int, a: Rect2) -> Array[float]:
	var live := clampf(a.size.y * 0.07, 8.0, 16.0)
	var cw := minf(14.0, a.size.x * 0.94 / (n + 2.0))
	var rh := minf(14.0, minf((a.size.y - live - 6.0) / (n + 1.0), cw * 2.0))
	return [cw, rh, live, a.get_center().y - (n * rh + live) * 0.5]

static func _sand_age(age: int, span: float) -> Color:
	var f := clampf(age / span, 0.0, 1.0)
	return INK.lerp(DIM, minf(f * 2.0, 1.0)).lerp(FILL, maxf(f * 2.0 - 1.0, 0.0))

# One finished row as at most two solid runs (the hole at the origin on even rows).
static func _sand_run(c: CanvasItem, t: int, mid: float, cw: float, y: float, h: float, color: Color) -> void:
	if t == 0:
		return
	var half := (t >> 1) + 0.5
	if t % 2 == 1 or cw < 1.5:
		_box(c, mid - half * cw, y, 2.0 * half * cw, h, color)
	else:
		_box(c, mid - half * cw, y, (half - 0.5) * cw, h, color)
		_box(c, mid + 0.5 * cw, y, (half - 0.5) * cw, h, color)

# state 0: settled row now; 1: the grain has not landed yet; 2: avalanche at round k (k < 0: before round 0).
static func _sand_at(x: int, now: int, state: int, k: int, mv: int) -> int:
	match state:
		0: return _stable(x, now)
		1: return _stable(x, now - 1)
		_: return _sand(x, k, mv) if k >= 0 else int(absi(x) <= mv)

static func sandpile(c: CanvasItem, now: int, before: int, e: float, a: Rect2) -> void:
	var tapping := before < now
	var f := _sand_fit(now, a)
	if tapping:
		var g := _sand_fit(before, a)
		for i in 4:
			f[i] = lerpf(g[i], f[i], e)
	var cw := f[0]
	var rh := f[1]
	var mid := a.get_center().x
	var gap := 1.0 if rh >= 4.0 else 0.0
	# History rows; very tall piles draw one strip per group of rows.
	var last := (before if tapping else now) - 1
	var stride := maxi(1, ceili(1.0 / rh))
	var t := 0
	while t <= last:
		var top := mini(t + stride - 1, last)
		_sand_run(c, top, mid, cw, f[3] + t * rh, maxf(1.0, (top - t + 1) * rh - gap), _sand_age(now - top, maxf(8.0, now * 0.9)))
		t += stride
	var y := f[3] + (last + 1) * rh
	var h := f[2]
	var drop := 1.0
	if tapping:
		drop = clampf(e / 0.2, 0.0, 1.0)
		var settle := clampf(e / 0.4, 0.0, 1.0)
		h = lerpf(f[2], rh, settle)
		_sand_run(c, before, mid, cw, y, h, _sand_age(1, 8.0).lerp(INK, 1.0 - settle))
		y += h
		h = f[2] * drop
	var state := 0
	var k := 0
	var mv := 0
	if tapping and drop < 1.0 and now % 2 == 1:
		state = 1
	elif tapping and now % 2 == 0:
		state = 2
		mv = (now >> 1) - 1
		k = -1
		if drop >= 1.0:
			k = floori(clampf((e - 0.2) / 0.8, 0.0, 1.0) * (2 * mv + 1))
	# Live row: one group of cells per ~1.5 px, so a pile of any width costs the same.
	var span := maxi(1, ceili(1.5 / cw))
	var hw := (now >> 1) + 1
	var lit := tapping and now % 2 == 1 and drop >= 1.0
	var x := -hw
	while x <= hw:
		var count := maxi(_sand_at(x, now, state, k, mv), _sand_at(x + mini(span - 1, 1), now, state, k, mv) if span > 1 else 0)
		if lit and x <= 0 and x + span > 0:
			count = 2
		if count > 0:
			_box(c, mid + (x - 0.5) * cw, y, span * cw - (1.0 if cw >= 4.0 else 0.0), maxf(h, 1.0), WHITE if count == 2 else INK)
		x += span
	if tapping and drop < 1.0 and now % 2 == 1 or state == 2 and drop < 1.0: # the falling grain
		var w := maxf(cw, 3.0)
		_box(c, mid - w * 0.5, lerpf(a.position.y, y, drop * drop), w, f[2], WHITE)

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

# Nothing here clips to the stage: a figure may rise behind the balance, and only its pixels are bounded.
# Fade toward an edge of the drawing area so nothing is cut by a hard line.
static func edge_fade(position: float, low: float, high: float, width: float) -> float:
	return clampf(minf(position - low, high - position) / width, 0.0, 1.0)

# Block size follows the stair height: big while the stair is short, the old 5 px once it is tall.
static func _golomb_block(a: Rect2, head: int) -> float:
	return clampf(a.size.y * 0.8 / float(maxi(1, Growth.golomb(maxi(head, 1)))), 5.0, 18.0)

# Filled rect whose alpha ramps to 0 over `width` pixels toward the y edges `low` and `high` (a real gradient, drawn as up to
# three quads). Pass INF for an edge that has no fade (a baseline that should stay solid).
static func fade_rect(c: CanvasItem, r: Rect2, ink: Color, low: float, high: float, width: float) -> void:
	assert(low + width <= high - width, "fade bands must not overlap")
	var top := maxf(r.position.y, low)
	r = Rect2(r.position.x, top, r.size.x, minf(r.end.y, high) - top)
	if not r.has_area():
		return
	if width <= 0.0:
		c.draw_rect(r, ink)
		return
	var cuts := [r.position.y, clampf(low + width, r.position.y, r.end.y), clampf(high - width, r.position.y, r.end.y), r.end.y]
	for i in range(3):
		var y0: float = cuts[i]
		var y1: float = cuts[i + 1]
		if y1 <= y0:
			continue
		var a0 := Color(ink, ink.a * edge_fade(y0, low, high, width))
		var a1 := Color(ink, ink.a * edge_fade(y1, low, high, width))
		if a0 == a1 or y1 - y0 < 0.5 or r.size.x < 0.5: # Slivers can't be triangulated; a flat tint is invisible.
			c.draw_rect(Rect2(r.position.x, y0, r.size.x, y1 - y0), a0.lerp(a1, 0.5))
		else:
			c.draw_polygon(
				PackedVector2Array([Vector2(r.position.x, y0), Vector2(r.end.x, y0), Vector2(r.end.x, y1), Vector2(r.position.x, y1)]),
				PackedColorArray([a0, a0, a1, a1]))

# Golomb: the stair of terms. Column i is G(i) blocks tall, so each height v is a flat run of G(v) columns: the stair
# describes its own step lengths. The camera keeps the newest column on the centre line.
static func golomb(c: CanvasItem, now: int, before: int, e: float, a: Rect2) -> void:
	var head := mini(now, INT_MAX - 4) + 1
	var tapping := before < now
	var block := _golomb_block(a, head)
	if tapping:
		block = lerpf(_golomb_block(a, head - 1), block, e) # No pop when the tallest value steps up.
	var column := block * 1.8
	var focus := float(head) - (1.0 - e if tapping else 0.0)
	var mid := a.get_center().x
	var ground := a.end.y - 2.0
	var top_edge := a.position.y
	var first := maxi(1, floori(focus - (mid - a.position.x) / column) - 1)
	var last := mini(head, ceili(focus + (a.end.x - mid) / column) + 1)
	for i in range(first, last + 1):
		var value := Growth.golomb(i)
		var x := roundf(mid + (float(i) - focus) * column - column * 0.5)
		var rise := float(value) * block
		var color := INK
		if i == head:
			rise *= e if tapping else 1.0
		else:
			color = DIM if value & 1 else OUTLINE
		color.a *= edge_fade(x + column * 0.5, a.position.x, a.end.x, 3.0 * column)
		var top := maxf(ground - rise, a.position.y)
		fade_rect(c, Rect2(x, top, column - 1.0, ground - top), color, top_edge, INF, 3.0 * column)
		# Seams take the same top fade as the column, or they would show as dark ticks over the faded part.
		var seams := PackedVector2Array()
		var seam_colors := PackedColorArray()
		var y := ground - block
		while y > top:
			seams.append(Vector2(x, roundf(y)))
			seams.append(Vector2(x + column - 1.0, roundf(y)))
			seam_colors.append(Color(SHADE, color.a * edge_fade(y, top_edge, INF, 3.0 * column)))
			y -= block
		if not seams.is_empty():
			c.draw_multiline_colors(seams, seam_colors, 1.0)

# Wave: the running total as a line, with each added step as a bar underneath. The 8-cycle of increments rises and
# falls like a sine, so the bar tops trace a wave while the line swells and eases.
# The camera rides the newest point, so the history slides away down-left.
static func wave(c: CanvasItem, now: int, before: int, e: float, a: Rect2) -> void:
	const DX := 12.0
	const DY := 2.2
	var bar_unit := a.size.y * 0.032 # Tallest bar (5) stays under the middle line near the tip.
	var tapping := before < now and now > 0
	var mid := a.get_center().x
	var origin_y := a.position.y + a.size.y * 0.5
	var gain := 0.0 if now == 0 else float(Growth.WAVE[(now - 1) % Growth.WAVE.size()])
	var sink := gain * (1.0 - e) if tapping else 0.0 # how far the previous point still is from the camera
	var steps := mini(now, ceili(maxf(mid - a.position.x, a.end.x - mid) / DX) + 2)
	var total := 0.0
	var later := Vector2(mid, origin_y)
	for back in range(0, steps + 1):
		var k := now - back
		var at := Vector2(mid + (float(k - now) + (1.0 - e if tapping else 0.0)) * DX, origin_y - (sink - total) * DY)
		if back == 0 and tapping:
			at = Vector2(mid, origin_y) # the tip stays under the camera
		if back > 0:
			var ink := INK if back == 1 else DIM
			ink.a *= edge_fade(at.x, a.position.x, a.end.x, 90.0)
			if back == 1 and tapping:
				ink.a *= e
			c.draw_line(at, later, ink, 2.0, true)
			c.draw_circle(later, 2.4, ink, true, -1.0, true)
			# The step just added, as a bar under its segment: the bar tops trace the sine the total is built from.
			var bar := float(Growth.WAVE[k % Growth.WAVE.size()]) * bar_unit
			ink.a *= 0.6
			c.draw_rect(Rect2(at.x + 1.0, a.end.y - 4.0 - bar, later.x - at.x - 2.0, bar), ink)
		later = at
		if k >= 1:
			total += float(Growth.WAVE[(k - 1) % Growth.WAVE.size()])
	c.draw_circle(later if now == 0 else Vector2(mid, origin_y), 4.0, WHITE, true, -1.0, true)

# Log add: a conveyor of binary numbers. Row i is the bits of i, so its length is exactly what that tap adds; the rows
# widen by one each time i reaches a power of two. The newest row is always at the bottom.
static func log_add(c: CanvasItem, now: int, before: int, e: float, a: Rect2) -> void:
	var tapping := before < now
	var bottom := a.end.y - GRID_PITCH
	var rows := ceili(a.size.y / GRID_PITCH) + 1
	for i in range(maxi(1, now - rows), now + 1):
		var y := bottom - float(now - i) * GRID_PITCH + ((1.0 - e) * GRID_PITCH if tapping and i < now else 0.0)
		var bits := Growth._bit_length(i)
		var fade := edge_fade(y + GRID_CELL * 0.5, a.position.y, a.end.y + GRID_PITCH, 2.5 * GRID_PITCH)
		var left := a.get_center().x - bits * GRID_PITCH * 0.5 + (GRID_PITCH - GRID_CELL) * 0.5
		for b in range(bits):
			var x := left + b * GRID_PITCH
			var ink := INK if i == now else DIM
			if i == now and tapping:
				ink = INK.lerp(WHITE, 1.0 - e)
				ink.a = e
			ink.a *= fade
			if (i >> (bits - 1 - b)) & 1 == 1:
				_box(c, x, y, GRID_CELL, GRID_CELL, ink)
			else:
				_box(c, x + GRID_CELL * 0.5 - 1.0, y + GRID_CELL * 0.5 - 1.0, 2.0, 2.0, ink)

# Triangular: row r of the pyramid has r blocks, filled from the centre outwards, so it stays symmetric on the
# centre line. Completing a row (the tap that lands on a triangular number) adds the step count again: the whole
# pyramid blooms outwards and a bright wave runs up through it. Rows are fixed size and climb out of view freely.
static func triangular(c: CanvasItem, now: int, before: int, e: float, a: Rect2) -> void:
	if now == 0:
		return
	var completed := _tri_root(now)
	var remaining := now - _tri(completed)
	var latest := completed if remaining == 0 else completed + 1
	var placed := latest if remaining == 0 else remaining
	var active := before < now
	var burst := active and remaining == 0
	var new_row := active and placed == 1 and latest > 1
	var base := a.end.y - GRID_PITCH
	var center := a.get_center().x
	var reach := mini(latest - 1, ceili((base - a.position.y) / GRID_PITCH) + 1)
	var surge := sin(PI * e) if burst else 0.0
	var spread := 1.0 + 1.3 * smoothstep(0.0, 1.0, e) if burst else 1.0
	var sweep := e * 1.4
	# Two passes: the settled pyramid, then (on a burst) its echo flying outwards.
	for echo in ([false, true] if burst else [false]):
		for offset in range(reach, -1, -1):
			var row := latest - offset
			var length := row if offset > 0 else placed
			var y := base - offset * GRID_PITCH + ((1.0 - e) * GRID_PITCH if new_row and offset > 0 else 0.0)
			var rise := clampf(float(offset) * GRID_PITCH / maxf(a.size.y, 1.0), 0.0, 1.0)
			var glow := surge * (0.35 + 0.65 * (1.0 - smoothstep(0.0, 0.3, absf(rise - sweep + 0.2))))
			var left := center - float(row - 1) * GRID_PITCH * 0.5
			var first := maxi(0, floori((a.position.x - left) / GRID_PITCH / spread) - 1)
			var last := mini(row - 1, ceili((a.end.x - left) / GRID_PITCH) + 1)
			var fade := edge_fade(y + GRID_CELL * 0.5, a.position.y, a.end.y + GRID_PITCH, 2.0 * GRID_PITCH)
			for col in range(first, last + 1):
				var delta := col - ((row - 1) >> 1)
				var ordinal := 2 * absi(delta) - int(delta > 0)
				if ordinal >= length:
					continue
				var x := left + col * GRID_PITCH
				var py := y
				var ink := INK if offset == 0 else DIM
				if echo:
					x = center + (x - center) * spread
					py = base + (y - base) * spread
					ink = Color(WHITE, 0.8 * (1.0 - smoothstep(0.3, 1.0, e)))
				else:
					ink = ink.lerp(WHITE, glow)
					if offset == 0 and ordinal == placed - 1 and active:
						ink = INK.lerp(WHITE, 1.0 - e)
						ink.a = smoothstep(0.0, 0.5, e)
				ink.a *= fade
				_grid_square(c, a, x, py, ink)

static func _grid_square(c: CanvasItem, a: Rect2, x: float, y: float, ink: Color, cell := GRID_CELL) -> void:
	var block := Rect2(roundf(x - cell * 0.5), roundf(y), cell, cell).intersection(a)
	if block.has_area():
		c.draw_rect(block, ink)

# Rule 90 is Pascal's triangle mod 2: cell j of row r is lit when j is a bit-subset of r. The stage counts every lit
# cell so far, so the whole triangle stays in view. Rows keep the grid pitch while they fit; after that the camera
# pulls back with the apex pinned and the newest row on the floor. A tap is the rule itself: every cell of the last
# row splits left and right, and two halves that meet cancel.
const RULE90_DENSE := 4.0 # below this pitch the rows are drawn as self-similar triangles instead of cells

static func rule90(c: CanvasItem, now: int, before: int, e: float, a: Rect2) -> void:
	var active := before < now
	var cut := float(now) - (1.0 - e if active else 0.0) # rows above the floor, fractional while a tap lands
	var floor_y := _rule90_floor(a)
	var pitch := _rule90_pitch(cut, a)
	var cell := pitch * GRID_CELL / GRID_PITCH
	var mid := roundf(a.get_center().x - GRID_CELL * 0.5) + GRID_CELL * 0.5
	var fresh := INK.lerp(WHITE, 1.0 - e) if active else INK
	if pitch < RULE90_DENSE:
		var bits := Growth._bit_length(now)
		var span := pow(2.0, bits)
		_sierpinski(c, Vector2(mid, floor_y - (cut + 1.0) * pitch), span * pitch, (cut + 1.0) / span, floor_y)
		var line := maxf(cell, 1.5)
		_rule90_line(c, now, bits - 1, mid, pitch, floor_y - line, line, fresh)
		return
	for row in range(before + 1 if active else now + 1): # at most room / RULE90_DENSE rows
		var age := (cut - row) * pitch
		var ink := _rule90_tint(age)
		if row == before:
			ink = INK.lerp(ink, e) if active else INK
		var y := floor_y - cell - age
		var j := row
		while true: # every bit-subset of row
			c.draw_rect(Rect2(mid + (2 * j - row) * pitch * 0.5 - cell * 0.5, y, cell, cell), ink)
			if j == 0:
				break
			j = (j - 1) & row
	if not active:
		return
	var born := Color(fresh, smoothstep(0.0, 0.4, e))
	var cancelled := Color(WHITE, 0.7 * smoothstep(0.0, 0.3, e) * (1.0 - e))
	var parent := before
	while true:
		for side: int in [-1, 1]:
			var column := 2 * parent - before + side
			var target := (column + now) >> 1
			var x := mid + (column - side * (1.0 - e)) * pitch * 0.5 - cell * 0.5
			c.draw_rect(Rect2(x, floor_y - cell, cell, cell), born if (now & target) == target else cancelled)
		if parent == 0:
			break
		parent = (parent - 1) & before

static func _rule90_floor(a: Rect2) -> float:
	return roundf(a.end.y - GRID_PITCH + GRID_CELL)

# Row spacing that keeps rows 0..cut inside the area, with a margin above the apex and at the sides.
static func _rule90_pitch(cut: float, a: Rect2) -> float:
	var room := _rule90_floor(a) - a.position.y - 2.5 * GRID_PITCH
	return minf(GRID_PITCH, minf(room, a.size.x - 2.0 * GRID_PITCH) / (cut + 1.0))

# Older rows cool toward the apex, where the balance sits in front of them.
static func _rule90_tint(age: float) -> Color:
	return DIM.lerp(OUTLINE, minf(age / (40.0 * GRID_PITCH), 0.5))

# Lit cells of row n when single cells are too small to tell apart: each set bit of n splits the row in two, and
# branches narrower than a pixel are drawn as one bar.
static func _rule90_line(c: CanvasItem, n: int, bit: int, x: float, pitch: float, y: float, cell: float, ink: Color) -> void:
	while bit >= 0 and (n >> bit) & 1 == 0:
		bit -= 1
	var spread := float(n & ((1 << (bit + 1)) - 1)) * pitch
	if spread < 1.0:
		c.draw_rect(Rect2(x - (spread + cell) * 0.5, y, spread + cell, cell), ink)
		return
	var half := float(1 << bit) * pitch * 0.5
	_rule90_line(c, n, bit - 1, x - half, pitch, y, cell, ink)
	_rule90_line(c, n, bit - 1, x + half, pitch, y, cell, ink)

# Self-similar triangle of height h (as wide as it is tall), keeping the part above the cut (a fraction of h).
static func _sierpinski(c: CanvasItem, apex: Vector2, h: float, cut: float, floor_y: float) -> void:
	if cut <= 0.0:
		return
	if h < RULE90_DENSE:
		var keep := minf(cut, 1.0) * h
		if keep > 0.25:
			var ink := _rule90_tint(floor_y - apex.y)
			c.draw_primitive(PackedVector2Array([apex, apex + Vector2(keep * 0.5, keep), apex + Vector2(-keep * 0.5, keep)]), PackedColorArray([ink, ink, ink]), PackedVector2Array())
		return
	var half := h * 0.5
	_sierpinski(c, apex, half, cut * 2.0, floor_y)
	if cut > 0.5:
		_sierpinski(c, apex + Vector2(-half * 0.5, half), half, cut * 2.0 - 1.0, floor_y)
		_sierpinski(c, apex + Vector2(half * 0.5, half), half, cut * 2.0 - 1.0, floor_y)

# Grow the 12-wide grid with the stage: up to 3x the shared pitch, 80% of the width, about 12 rows tall.
static func primes_pitch(a: Rect2) -> float:
	return clampf(minf(a.size.x * 0.8 / 12.0, a.size.y / 12.0), GRID_PITCH, 3.0 * GRID_PITCH)

# Primes: the natural numbers in rows of twelve, newest row at the bottom. Primes are bright blocks and fall only
# in four columns (1, 5, 7, 11); composites are small dim dots. A new prime also rings out, since it adds itself.
static func primes(c: CanvasItem, now: int, before: int, e: float, a: Rect2) -> void:
	const WIDTH := 12
	var active := before < now
	var latest := now / WIDTH
	var new_row := active and now % WIDTH == 0
	var pitch := primes_pitch(a)
	var cell := pitch * GRID_CELL / GRID_PITCH
	var base := a.end.y - pitch
	var mid := a.get_center().x
	var rows := ceili(a.size.y / pitch) + 1
	for row in range(maxi(0, latest - rows), latest + 1):
		var y := base - float(latest - row) * pitch + ((1.0 - e) * pitch if new_row and row < latest else 0.0)
		var fade := edge_fade(y + cell * 0.5, a.position.y, a.end.y + pitch, 2.5 * pitch)
		for col in range(WIDTH):
			var i := row * WIDTH + col
			if i < 1 or i > now:
				continue
			var x := mid + (col - (WIDTH - 1) * 0.5) * pitch
			var newest := i == now and active
			var ink := INK if row == latest else DIM
			ink.a *= fade
			if _prime(i):
				if newest:
					ink = INK.lerp(WHITE, 1.0 - e)
					ink.a = smoothstep(0.0, 0.4, e)
					var ring := cell * (0.6 + 2.2 * e)
					c.draw_arc(Vector2(x, y + cell * 0.5), ring, 0.0, TAU, 32, Color(WHITE, 0.7 * (1.0 - e)), maxf(1.5, cell / 6.0), true)
				_grid_square(c, a, x, y, ink, cell)
			else:
				if newest:
					ink.a = e
				var dot := maxf(2.0, cell * 0.22)
				_box(c, x - dot * 0.5, y + (cell - dot) * 0.5, dot, dot, ink)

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

const FER_CAP := 160 # largest partitioned number drawn exactly; beyond it every part is scaled up
const FER_TILES := 96
static var _fer_t := PackedFloat64Array() # [m * (FER_CAP + 1) + k] = partitions of m into parts of size <= k
static var _fer_gallery := {}

static func _fer_ready() -> void:
	if not _fer_t.is_empty():
		return
	var w := FER_CAP + 1
	_fer_t.resize(w * w)
	for m in w:
		for k in range(1, w):
			_fer_t[m * w + k] = 1.0 if m == 0 else _fer_t[m * w + k - 1] + (_fer_t[(m - k) * w + k] if m >= k else 0.0)

# The partition of `size` at this place in the lexicographic list (largest first part first).
static func _fer_unrank(size: int, rank: float) -> PackedInt32Array:
	var parts := PackedInt32Array()
	var left := size
	var j := size
	while left > 0:
		j = mini(j, left)
		while j > 1:
			var count := _fer_t[(left - j) * (FER_CAP + 1) + j]
			if rank < count:
				break
			rank -= count
			j -= 1
		parts.append(j)
		left -= j
	return parts

# Evenly spaced partitions of s = n + 3 across the whole lexicographic list, from one long row to one tall column
# (every partition while there are few). Past FER_CAP they are partitions of s/b with every part multiplied by b.
static func _fer_tiles(s: int) -> Array:
	if _fer_gallery.has(s):
		return _fer_gallery[s]
	_fer_ready()
	if _fer_gallery.size() > 3:
		_fer_gallery.clear()
	var scale := (s + FER_CAP - 1) / FER_CAP
	var size := s / scale
	var total := _fer_t[size * (FER_CAP + 1) + size]
	var tiles := mini(FER_TILES, int(total))
	var list := []
	for i in tiles:
		var parts := _fer_unrank(size, floorf((i + 0.5) * total / tiles))
		for j in parts.size():
			parts[j] *= scale
		if s > size * scale:
			parts.append(s - size * scale)
		list.append(parts)
	_fer_gallery[s] = list
	return list

# Grid (columns, pitch) that makes k tiles as big as the area allows.
static func _fer_grid(k: int, a: Rect2) -> Vector2:
	for pitch in range(110, 5, -1):
		var cols := floori(a.size.x / pitch)
		if cols > 0 and ceili(float(k) / cols) * pitch <= a.size.y:
			return Vector2(cols, pitch)
	return Vector2(maxf(1.0, floorf(a.size.x / 6.0)), 6.0)

static func _fer_at(i: int, k: int, grid: Vector2, a: Rect2) -> Vector2:
	var cols := mini(k, int(grid.x))
	var rows := ceili(float(k) / grid.x)
	var origin := a.get_center() - Vector2(cols, rows) * grid.y * 0.5
	return origin + Vector2(i % int(grid.x) + 0.5, i / int(grid.x) + 0.5) * grid.y

# One Young diagram centred on `at`. A partition that still contains a 1 is the previous generation with a 1 added
# (dim, its newest cell bright); a partition without 1s is new this generation (gold).
static func _fer_draw(c: CanvasItem, parts: PackedInt32Array, at: Vector2, box: float, alpha: float) -> void:
	var rows := parts.size()
	var unit := minf(14.0, box / maxi(parts[0], rows))
	var corner := at - Vector2(parts[0], rows) * unit * 0.5
	var body := (DIM if parts[rows - 1] == 1 else INK)
	body.a = alpha
	var gap := 1.0 if unit >= 4.0 else 0.0
	var i := 0
	while i < rows:
		var j := i
		while j + 1 < rows and parts[j + 1] == parts[i]:
			j += 1
		if gap > 0.0:
			for r in range(i, j + 1):
				for q in parts[i]:
					c.draw_rect(Rect2(corner + Vector2(q, r) * unit, Vector2.ONE * (unit - gap)), body)
		else:
			c.draw_rect(Rect2(corner + Vector2(0, i) * unit, Vector2(parts[i], j - i + 1) * unit), body)
		i = j + 1
	var tip := WHITE
	tip.a = alpha
	c.draw_rect(Rect2(corner + Vector2(parts[rows - 1] - 1, rows - 1) * unit, Vector2.ONE * maxf(unit - gap, 1.0)), tip)

# A gallery of Young diagrams: the partitions of s, sampled evenly through the whole list so the shapes sweep from one
# long row to one tall column. A tap makes every shape one cell bigger, adds the partitions that are new, and the
# camera refits the grid so the count p(s) keeps multiplying until the gallery is full; then the shapes keep growing.
static func ferrers(c: CanvasItem, now: int, before: int, e: float, a: Rect2) -> void:
	var s := mini(now, 100000) + 3
	var tiles := _fer_tiles(s)
	var grid := _fer_grid(tiles.size(), a)
	var tapping := before < now
	if not tapping:
		for i in tiles.size():
			_fer_draw(c, tiles[i], _fer_at(i, tiles.size(), grid, a), grid.y * 0.8, 1.0)
		return
	var old := _fer_tiles(s - 1)
	var old_grid := _fer_grid(old.size(), a)
	for i in tiles.size():
		var j := i * old.size() / tiles.size()
		var from := _fer_at(j, old.size(), old_grid, a)
		var at := from.lerp(_fer_at(i, tiles.size(), grid, a), e)
		var box := lerpf(old_grid.y, grid.y, e) * 0.8
		_fer_draw(c, old[j], at, box, 1.0 - e)
		_fer_draw(c, tiles[i], at, box, e)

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

static func _sq_rects(sides: Array[int], u: float, a: Rect2) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	if sides.is_empty():
		return rects
	var x := a.get_center().x - _sq_width(sides) * u * 0.5
	var bottom := a.get_center().y + sides[0] * u * 0.5
	for side in sides:
		rects.append(Rect2(x, bottom - side * u, side * u, side * u))
		x += (side + 1) * u
	return rects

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
		# Squares as solids once single blocks are only a few pixels. On a tap each square slides and resizes from its
		# old packing, squares that change pulse white, merged ones fade out, and a sliver drops onto the last square.
		var rects := _sq_rects(sides, u, a)
		var old_rects := _sq_rects(previous_sides, u, a) if tapping else rects
		for index in range(rects.size(), old_rects.size()):
			c.draw_rect(old_rects[index], Color(INK, 1.0 - e))
		for index in rects.size():
			var r := rects[index]
			var color := DIM if index == 0 else INK
			if index < old_rects.size():
				r = Rect2(old_rects[index].position.lerp(r.position, e), old_rects[index].size.lerp(r.size, e))
				if previous_sides[index] != sides[index]:
					color = color.lerp(WHITE, 0.7 * sin(PI * e))
			else:
				r = Rect2(r.position + r.size * (1.0 - e), r.size * e)
				color = Color(color.lerp(WHITE, 0.7 * sin(PI * e)), e)
			c.draw_rect(r, color)
		if tapping and e < 1.0:
			var last := rects[rects.size() - 1]
			var sliver := maxf(2.0, u)
			c.draw_rect(Rect2(last.end.x - sliver, last.position.y - sliver - (1.0 - e) * 6.0 * sliver, sliver, sliver), Color(WHITE, 1.0 - e))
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
	var v := u # a true cube: the side edge is as long as the top diamond's side (u * 1.118) at 2:1, 0.7 read as flat tiles
	var origin := a.get_center()
	# Last tap's newest cube cools white -> gold, and a layer that just closed cools gold -> dim, instead of snapping.
	var cool := 1.0 - e if tapping else 0.0
	var closing := tapping and rem == 0
	var prev := Vector2i(d - 2, 1) if rem == 0 else (Vector2i(d - 1, 0) if rem == 1 else Vector2i(-1, -1))
	if rem >= 2:
		var pi := 0
		while _diagonal_start(d, pi + 1) <= rem - 2:
			pi += 1
		prev = Vector2i(pi, rem - 2 - _diagonal_start(d, pi))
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
			if tapping and not newest:
				if closing and not fresh:
					face = DIM.lerp(INK, cool) # the layer that just closed
				if prev == Vector2i(i, j):
					face = face.lerp(WHITE, cool)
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
