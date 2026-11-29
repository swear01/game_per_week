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
		"square_partitions": squares(c, Growth.square_partition_size(now), a)
		"partitions": ferrers(c, now, before, e, a)
		"plane_partitions": plane(c, mini(now, INT_MAX - 3) + 3, a)
		_: return

static func _box(c: CanvasItem, x: float, y: float, w: float, h: float, color: Color) -> void:
	var left := roundf(x)
	var top := roundf(y)
	c.draw_rect(Rect2(left, top, maxf(1.0, roundf(x + w) - left), maxf(1.0, roundf(y + h) - top)), color)

# Reveal the integer points on the actual annulus, in the order the expanding circle meets them.
static func lattice(c: CanvasItem, now: int, before: int, e: float, a: Rect2) -> void:
	var r := mini(now, INT_MAX - 1) + 1
	var origin := a.get_center()
	var extent := minf(a.size.x, a.size.y) * 0.46
	var pitch := minf(22.0, extent / (float(r) + 0.55))
	var tapping := before < now
	var sweep := float(r - 1) + e if tapping else float(r)
	var old_radius := (r - 1) * pitch
	if pitch < 3.2:
		c.draw_circle(origin, old_radius, SHADE, true, -1.0, true)
	c.draw_arc(origin, r * pitch, 0, TAU, 112, OUTLINE, 1.0, true)
	if tapping and old_radius > 0.0:
		c.draw_arc(origin, old_radius, 0, TAU, 112, DIM, 1.0, true)
	c.draw_arc(origin, maxf(0.1, sweep * pitch), 0, TAU, 112, INK, 1.5, true)
	# At subpixel spacing the disc is continuous at this resolution.
	if r > 320:
		return
	var outer_squared := r * r
	var inner_squared := (r - 1) * (r - 1)
	for x in range(-r, r + 1):
		var last_y := floori(sqrt(outer_squared - x * x))
		var inner_y := floori(sqrt(inner_squared - x * x)) if absi(x) < r else -1
		if pitch >= 3.2:
			for y in range(-inner_y, inner_y + 1):
				c.draw_circle(origin + Vector2(x, y) * pitch, maxf(0.8, pitch * 0.24), DIM)
		for y in range(inner_y + 1, last_y + 1):
			var distance := sqrt(x * x + y * y)
			var reached := not tapping or distance <= sweep
			var color := WHITE if reached and now > 0 else (DIM if reached else FILL)
			var dot := clampf(pitch * (0.30 if reached else 0.10), 0.55, 6.5)
			c.draw_circle(origin + Vector2(x, y) * pitch, dot, color)
			if y > 0:
				c.draw_circle(origin + Vector2(x, -y) * pitch, dot, color)

# n grains dropped on the origin settle by toppling (≥2 grains → one to each side). Stable pile: |x| ≤ n/2, and the
# origin is empty exactly when n is even. even → odd just fills the origin; odd → even splits and travels outward.
static func sandpile(c: CanvasItem, now: int, before: int, e: float, a: Rect2) -> void:
	var tapping := before < now
	var wmax := clampi(floori((a.size.x / 8.0 - 1.0) / 2.0), 2, 40)
	var hw := mini(now / 2 + 1, wmax)
	var cs := clampf(minf(floorf(a.size.x / (2 * hw + 1)), floorf(a.size.y / 4.0)), 3.0, 20.0)
	var mid := a.get_center().x
	var ground := a.position.y + 0.76 * a.size.y
	var drop := clampf(e / 0.2, 0.0, 1.0) if tapping else 1.0
	var cascade := tapping and now % 2 == 0
	var mv := 0
	var k := -1 # cascade round; -1 while the new grain is still falling
	if cascade:
		mv = now / 2 - 1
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
	for x in range(-hw, hw + 1):
		var now_count := _stable(x, now)
		var was := _stable(x, now - 1) if now > 0 else 0
		if cascade:
			now_count = _sand(x, k, mv) if k >= 0 else int(absi(x) <= mv)
			was = _sand(x, k - 1, mv) if k > 0 else int(absi(x) <= mv)
		elif tapping and drop < 1.0:
			now_count = was # the grain has not landed yet
		var left := mid + x * cs - cs / 2.0
		for g in range(now_count):
			_box(c, left, ground - (g + 1) * cs, cs - 1.0, cs - 1.0, INK if now_count != was or now_count == 2 else DIM)
		if was > now_count and not cascade: # what the last press emptied
			c.draw_rect(Rect2(roundf(left), roundf(ground - was * cs), cs - 1.0, cs - 1.0), OUTLINE, false, 1.0)
	if tapping and drop < 1.0: # the falling grain
		var landing := ground - ((1 if now % 2 == 0 else 0) + 1) * cs
		_box(c, mid - cs / 2.0, lerpf(a.position.y, landing, drop * drop), cs - 1.0, cs - 1.0, WHITE)
	if now / 2 + 1 > wmax: # the pile continues beyond the window
		for side in [-1, 1]:
			for i in range(3):
				c.draw_rect(Rect2(clampf(mid + side * (hw + 0.5) * cs - 1 + side * i * 3, a.position.x, a.end.x - 1), ground - cs * 1.5, 1, 1), OUTLINE)
	c.draw_rect(Rect2(mid - cs, ground + 1, 2.0 * cs, 1), OUTLINE) # origin tick
	c.draw_rect(Rect2(roundf(mid) - 1, ground + 1, 2, 2), WHITE)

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
static func _edge_fade(position: float, low: float, high: float, width: float) -> float:
	return clampf(minf(position - low, high - position) / width, 0.0, 1.0)

# Golomb: the stair of terms. Column i is G(i) blocks tall, so each height v is a flat run of G(v) columns: the stair
# describes its own step lengths. Fixed block size; the camera keeps the newest column on the centre line.
static func golomb(c: CanvasItem, now: int, before: int, e: float, a: Rect2) -> void:
	const COLUMN := 9.0
	const BLOCK := 5.0
	var head := mini(now, INT_MAX - 4) + 1
	var tapping := before < now
	var focus := float(head) - (1.0 - e if tapping else 0.0)
	var mid := a.get_center().x
	var ground := a.end.y - 2.0
	var first := maxi(1, floori(focus - (mid - a.position.x) / COLUMN) - 1)
	var last := mini(head, ceili(focus + (a.end.x - mid) / COLUMN) + 1)
	for i in range(first, last + 1):
		var value := Growth.golomb(i)
		var x := roundf(mid + (float(i) - focus) * COLUMN - COLUMN * 0.5)
		var rise := float(value) * BLOCK
		var color := INK
		if i == head:
			rise *= e if tapping else 1.0
		else:
			color = DIM if value & 1 else OUTLINE
		color.a *= _edge_fade(x + COLUMN * 0.5, a.position.x, a.end.x, 3.0 * COLUMN)
		var top := maxf(ground - rise, a.position.y)
		c.draw_rect(Rect2(x, top, COLUMN - 1.0, ground - top), color)
		var seams := PackedVector2Array()
		var y := ground - BLOCK
		while y > top:
			seams.append(Vector2(x, roundf(y)))
			seams.append(Vector2(x + COLUMN - 1.0, roundf(y)))
			y -= BLOCK
		if not seams.is_empty():
			c.draw_multiline(seams, Color(SHADE, color.a), 1.0)

# Wave: the running total as a line. Its slope at tap k is the k-th increment of the 8-cycle, so the line swells and
# eases like a sine. The camera rides the newest point, so the history slides away down-left.
static func wave(c: CanvasItem, now: int, before: int, e: float, a: Rect2) -> void:
	const DX := 12.0
	const DY := 2.2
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
			ink.a *= _edge_fade(at.x, a.position.x, a.end.x, 90.0)
			if back == 1 and tapping:
				ink.a *= e
			c.draw_line(at, later, ink, 2.0, true)
			c.draw_circle(later, 2.4, ink, true, -1.0, true)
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
		var fade := _edge_fade(y + GRID_CELL * 0.5, a.position.y, a.end.y + GRID_PITCH, 2.5 * GRID_PITCH)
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
			var fade := _edge_fade(y + GRID_CELL * 0.5, a.position.y, a.end.y + GRID_PITCH, 2.0 * GRID_PITCH)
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

static func _grid_square(c: CanvasItem, a: Rect2, x: float, y: float, ink: Color) -> void:
	var block := Rect2(roundf(x - GRID_CELL * 0.5), roundf(y), GRID_CELL, GRID_CELL).intersection(a)
	if block.has_area():
		c.draw_rect(block, ink)

# Rule 90: Pascal's triangle mod 2, Sierpinski rows centred on the axis. Cell j of row r is lit when C(r, j) is odd,
# i.e. j is a bit-subset of r (the neighbour-XOR step). The newest row sits at the bottom and the rest climbs.
static func rule90(c: CanvasItem, now: int, before: int, e: float, a: Rect2) -> void:
	var active := before < now
	var half := GRID_PITCH * 0.5
	var base := a.end.y - GRID_PITCH
	var reach := mini(now, ceili((base - a.position.y) / GRID_PITCH) + 1)
	var mid := a.get_center().x
	var half_view := ceili(a.size.x * 0.5 / half) + 1
	for offset in range(reach, -1, -1):
		var row := now - offset
		var y := base - offset * GRID_PITCH + ((1.0 - e) * GRID_PITCH if active and offset > 0 else 0.0)
		var fade := _edge_fade(y + GRID_CELL * 0.5, a.position.y, a.end.y + GRID_PITCH, 2.5 * GRID_PITCH)
		var ink := INK if offset == 0 else DIM.lerp(OUTLINE, minf(offset / 40.0, 0.7))
		if offset == 0 and active:
			ink = INK.lerp(WHITE, 1.0 - e)
			ink.a = e
		ink.a *= fade
		var first := -half_view + ((row ^ half_view) & 1)
		for column in range(first, half_view + 1, 2):
			var j := (row >> 1) + ((column + (row & 1)) >> 1)
			if j >= 0 and j <= row and (row & j) == j:
				_grid_square(c, a, mid + column * half, y, ink)

# Primes: the natural numbers in rows of twelve, newest row at the bottom. Primes are bright blocks and fall only
# in four columns (1, 5, 7, 11); composites are small dim dots. A new prime also rings out, since it adds itself.
static func primes(c: CanvasItem, now: int, before: int, e: float, a: Rect2) -> void:
	const WIDTH := 12
	var active := before < now
	var latest := now / WIDTH
	var new_row := active and now % WIDTH == 0
	var base := a.end.y - GRID_PITCH
	var mid := a.get_center().x
	var rows := ceili(a.size.y / GRID_PITCH) + 1
	for row in range(maxi(0, latest - rows), latest + 1):
		var y := base - float(latest - row) * GRID_PITCH + ((1.0 - e) * GRID_PITCH if new_row and row < latest else 0.0)
		var fade := _edge_fade(y + GRID_CELL * 0.5, a.position.y, a.end.y + GRID_PITCH, 2.5 * GRID_PITCH)
		for col in range(WIDTH):
			var i := row * WIDTH + col
			if i < 1 or i > now:
				continue
			var x := mid + (col - (WIDTH - 1) * 0.5) * GRID_PITCH
			var newest := i == now and active
			var ink := INK if row == latest else DIM
			ink.a *= fade
			if _prime(i):
				if newest:
					ink = INK.lerp(WHITE, 1.0 - e)
					ink.a = smoothstep(0.0, 0.4, e)
					var ring := GRID_CELL * (0.6 + 2.2 * e)
					c.draw_arc(Vector2(x, y + GRID_CELL * 0.5), ring, 0.0, TAU, 32, Color(WHITE, 0.7 * (1.0 - e)), 1.5, true)
				_grid_square(c, a, x, y, ink)
			else:
				if newest:
					ink.a = e
				_box(c, x - 1.0, y + GRID_CELL * 0.5 - 1.0, 2.0, 2.0, ink)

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

# Removing one singleton gives a bijection to the previous size. The two
# remaining partitions of four have no singleton and are genuinely new.
static func _partition_samples(s: int) -> Array[Array]:
	if s == 3:
		return [[3], [2, 1], [1, 1, 1]]
	if s == 4:
		return [[3, 1], [2, 1, 1], [1, 1, 1, 1], [4], [2, 2]]
	return [[s], [s - 1, 1], [s - 2, 2]]

static func ferrers(c: CanvasItem, now: int, before: int, e: float, a: Rect2) -> void:
	var s := mini(now, INT_MAX - 3) + 3
	var examples := _partition_samples(s)
	var unit := minf(14.0, minf(a.size.x / 20.0, a.size.y / (12.0 if s <= 4 else 7.0)))
	var spacing := unit * 1.18
	var slot := minf(a.size.x / 3.0, unit * 7.5)
	for i in examples.size():
		var regroup := s == 4 and i >= 3
		var mid := a.get_center().x + (i - (3.5 if regroup else 1.0)) * slot
		var ground := a.get_center().y - unit if s <= 4 and not regroup else a.end.y - unit * 0.4
		var top := a.get_center().y + unit * 0.25 if regroup else a.position.y + unit * 0.3
		var actual: Array = examples[i]
		var added := s == 4 and not regroup
		var motion := s == 4 and before < now
		var progress := 1.0
		if motion:
			progress = clampf((e - 0.38) / 0.62, 0.0, 1.0) if regroup else clampf(e / 0.44, 0.0, 1.0)
		if regroup and motion and e < 0.38:
			continue
		_partition_piles(c, actual, mid, ground, top, unit, spacing, added, regroup, progress)

static func _partition_piles(c: CanvasItem, sizes: Array, mid: float, ground: float, top: float, unit: float, spacing: float, added: bool, regroup: bool, progress: float) -> void:
	var prior_columns := sizes.size() - int(added)
	var left := mid - (prior_columns - 1) * spacing * 0.5
	var visible_rows := maxi(1, floori((ground - top) / spacing))
	var placed := 0
	for column in sizes.size():
		var rows: int = sizes[column]
		for row in mini(rows, visible_rows):
			var at := Vector2(left + column * spacing, ground - (row + 0.5) * spacing)
			var color := INK
			if added and column == sizes.size() - 1:
				at.y -= (1.0 - progress) * unit * 1.8
				color.a = progress
			elif regroup:
				# The same four visible blocks move from a loose row into two alternative arrangements.
				at = Vector2(mid + (placed - 1.5) * spacing, ground - 0.5 * spacing).lerp(at, progress)
			c.draw_rect(Rect2(at - Vector2.ONE * unit * 0.46, Vector2.ONE * unit * 0.92), color)
			placed += 1
		if rows > visible_rows:
			# The tall pile continues above this drawing window. Do not fake a whole stack.
			var x := left + column * spacing
			var y := ground - (visible_rows - 0.5) * spacing
			c.draw_rect(Rect2(x - unit * 0.46, top, unit * 0.92, maxf(0.0, y - top)), INK)

# Blocks are repacked into the biggest squares that fit (1, 4, 9, …).
static func squares(c: CanvasItem, s: int, a: Rect2) -> void:
	var sides: Array[int] = []
	var rest := maxi(0, s)
	var total := 0
	while rest > 0:
		var side := int(sqrt(float(rest)))
		while side > rest / side:
			side -= 1
		sides.append(side)
		total += side
		rest -= side * side
	if sides.is_empty():
		return
	var gap := 2.0
	var u := minf(14.0, minf((a.size.x - gap * sides.size()) / total, a.size.y / sides[0]))
	var x := a.get_center().x - (total * u + gap * (sides.size() - 1)) / 2.0
	for index in range(sides.size()):
		var px := sides[index] * u
		c.draw_rect(Rect2(x, a.end.y - px, px, px), DIM if index % 2 == 0 else OUTLINE)
		if u >= 4.0:
			for line in range(1, sides[index]):
				c.draw_rect(Rect2(roundf(x + line * u), a.end.y - px, 1, px), SHADE)
				c.draw_rect(Rect2(x, roundf(a.end.y - px + line * u), px, 1), SHADE)
		x += px + gap

# Cubes are added in order of i+j+k (every prefix is a valid plane partition: heights never rise along either axis).
static func plane(c: CanvasItem, s: int, a: Rect2) -> void:
	var d := floori(pow(6.0 * s, 1.0 / 3.0))
	while _tetra(d) < 0 or _tetra(d) > s:
		d -= 1
	while _tetra(d + 1) >= 0 and _tetra(d + 1) <= s:
		d += 1
	var rem := s - _tetra(d)

	# Keep the origin and last full-view scale when the lower layers fall out of view.
	var short_side := minf(a.size.x, a.size.y)
	var capacity := clampi(floori(short_side / 5.0) - 1, 1, 20)
	var span := mini(d, capacity)
	var u := minf(14.0, short_side / (2.0 * span + 6.0))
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
			var top := _iso(origin, u, v, i, j, z)
			var right := _iso(origin, u, v, i + 1, j, z)
			var front := _iso(origin, u, v, i + 1, j + 1, z)
			var left := _iso(origin, u, v, i, j + 1, z)
			var drop := Vector2(0, z * v)
			c.draw_colored_polygon(PackedVector2Array([left, front, front + drop, left + drop]), OUTLINE)
			c.draw_colored_polygon(PackedVector2Array([right, front, front + drop, right + drop]), FILL)
			var face := WHITE if newest else (INK if fresh else DIM)
			c.draw_colored_polygon(PackedVector2Array([top, right, front, left]), face)
			c.draw_polyline(PackedVector2Array([top, right, front, left, top]), SHADE, 1.0, true)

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
