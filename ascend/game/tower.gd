extends Control

const INK := Color("#d9c58b")
const DIM := Color("#988764")
const FILL := Color("#4b4130")
const SHADE := Color("#24201a")
const OUTLINE := Color("#625744")
const WHITE := Color("#e9e6dd")
const Growth = preload("res://growth.gd")
const Early = preload("res://early_patterns.gd")
const Large = preload("res://large_patterns.gd")
const Late = preload("res://late_power_motion.gd")
const LateSequences = preload("res://late_sequences.gd")

const TAP_MS := 130.0

var stack_headroom := 0.0 # Space from the diagram to the top of the play screen.
var grid_side_room := 0.0
var series := 0
var step := 0
var cell := 3
var pitch := 5
var base_y := 0
var center := 0
var _tapping := false
var _started := 0
var _ready_seen := false

func show_progress(current: int, count: int, _target: int) -> void:
	var tapped := _ready_seen and current == series and count == step + 1
	_ready_seen = true
	series = current
	step = count
	_tapping = tapped and size.x >= 50.0 and not _reduced()
	_started = Time.get_ticks_msec()
	set_process(_tapping)
	queue_redraw()

func _reduced() -> bool:
	return DisplayServer.has_method("accessibility_should_reduce_animation") and int(DisplayServer.accessibility_should_reduce_animation()) > 0 # -1 means unsupported

func _process(_delta: float) -> void:
	if float(Time.get_ticks_msec() - _started) >= _tap_ms():
		_tapping = false
		set_process(false)
	queue_redraw()

func _progress() -> float:
	return float(Time.get_ticks_msec() - _started) if _tapping else 1e9

func _ready() -> void:
	clip_contents = true
	set_process(false)

func _tap_ms() -> float:
	var late := Late.tap_ms(Growth.key(series))
	if late > 0.0:
		return late
	if series >= 29:
		return LateSequences.tap_ms(Growth.key(series))
	match Growth.key(series):
		"pi": return 360.0
		"harmonic", "inverse_sqrt": return 260.0
		"sandpile": return 360.0
		"partitions": return 300.0
		"fib": return 380.0
		"double", "graphs": return 300.0
		"pi_digits": return 220.0
		"factorial": return 340.0
		"lattice_circle": return 230.0
		"golomb", "wave", "log_add", "rule90": return 280.0
		"triangular":
			return 440.0 if Early._tri(Early._tri_root(step)) == step else 260.0
		"primes":
			return 400.0 if Early._prime(step) else 260.0
	return TAP_MS

func _area() -> Rect2:
	var margin := maxf(6.0, float(cell))
	return Rect2(margin, 4.0, size.x - 2.0 * margin, maxf(0.0, base_y - 7.0))

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()

func _draw() -> void:
	if size.x < 50.0 or size.y < 20.0:
		return
	center = floori(size.x / 2.0)
	cell = clampi(floori(minf(size.x / 31.0, size.y / 13.0)), 3, 18)
	pitch = cell + 2
	base_y = floori(size.y) - cell - 3
	var t := _progress()
	var e := 1.0 - pow(1.0 - clampf(t / _tap_ms(), 0.0, 1.0), 2.0)
	_shape(series, step, step - 1 if _tapping else step, e)

func _stack_width() -> int:
	return floori(minf(size.x * 0.4, 6.0 * pitch) / 2.0) * 2

func _shape(count: int, now: int, before: int, e: float) -> void:
	var area := _area()
	if area.size.y < 12.0 or area.size.x < 30.0:
		return
	if count == 0:
		_draw_circle(now, before, e)
	elif count <= 2:
		_draw_stack(now, before, e, count == 2)
	elif count < 14:
		var key := Growth.key(count)
		if key in ["triangular", "rule90", "log_add", "primes", "golomb"]:
			var viewport_top := -stack_headroom
			area = Rect2(-grid_side_room, viewport_top, size.x + 2.0 * grid_side_room, area.end.y - viewport_top)
		Early.draw(self, key, now, before, e, area)
	else:
		Large.draw(self, Growth.key(count), now, e, area)

# Semicircle ledger: layer k is the half polygon with 2^k chords. Every layer so
# far stays on screen, inscribed in the arc and fading with age; each tap pushes
# the newest layer's new vertices out to the arc and fills the slivers it won.
# Once chords go sub-pixel the layers merge into the arc (drawn gold), and an
# inset shows the gap between arc and the last three layers, which keeps shrinking.
func _pi_vertex(c: Vector2, radius: float, k: int, j: int) -> Vector2:
	var a := PI * (1.0 - float(j) / float(1 << k))
	return c + Vector2(cos(a), -sin(a)) * radius

# Radial gap, as a fraction of R, at angle m past a vertex of layer k (spacing d).
func _pi_gap(d: float, m: float) -> float:
	return 2.0 * sin(m * 0.5) * sin((d - m) * 0.5) / cos(m - d * 0.5)

func _draw_circle(now: int, before: int, e: float) -> void:
	var area := _area()
	var radius := minf(area.size.x * 0.47, area.size.y * 0.9)
	var c := Vector2(area.get_center().x, area.end.y - 2.0)
	var n := mini(now, 30)
	var animating := before < now and now <= 30 and e < 1.0
	var kv := clampi(floori(log(PI * radius / 3.5) / log(2.0)), 1, 9)
	var top := mini(n, kv)
	var arc := PackedVector2Array()
	for j in range(0, 97):
		arc.append(c + Vector2.from_angle(-PI * j / 96.0) * radius)
	draw_polyline(arc, INK if n > kv else OUTLINE, 1.4 if n > kv else 1.2, true)
	var prev := PackedVector2Array()
	for k in range(0, top + 1):
		var grow := animating and k == n
		var age := float(n - k) - (1.0 - e if animating and k < n else 0.0)
		var ink := Large._age_ink(age)
		var pts := PackedVector2Array()
		for j in range(0, (1 << k) + 1):
			var p := _pi_vertex(c, radius, k, j)
			if grow and j % 2 == 1:
				p = ((_pi_vertex(c, radius, k, j - 1) + _pi_vertex(c, radius, k, j + 1)) * 0.5).lerp(p, e)
			pts.append(p)
		if k > 0:
			for i in range(0, 1 << (k - 1)):
				draw_colored_polygon(PackedVector2Array([pts[2 * i], pts[2 * i + 1], pts[2 * i + 2]]), ink.lerp(SHADE, 0.5 if age < 1.0 else 0.65))
		prev = pts
		draw_polyline(pts, ink, 2.4 if age < 1.0 else 1.2, true)
	if top == n and n > 0:
		for j in range(1, prev.size(), 2):
			draw_circle(prev[j], 2.5, WHITE.lerp(INK, 1.0 - e), true, -1.0, true)
	if PI * radius / float(1 << n) < 8.0 and n >= 3:
		_draw_gap_inset(Vector2(c.x, c.y - radius * 0.5), minf(area.size.x * 0.5, 150.0), n, e if animating else 1.0)

# Gap between arc (top line) and layers n-2..n, magnified around the top vertex;
# the newest profile morphs from the previous layer's to its own while tapping.
func _draw_gap_inset(origin: Vector2, w: float, n: int, e: float) -> void:
	var h := 30.0
	var left := origin.x - w * 0.5
	draw_rect(Rect2(left, origin.y - 6.0, w, h + 12.0), SHADE)
	draw_line(Vector2(left, origin.y), Vector2(left + w, origin.y), INK, 1.2)
	var span := PI / float(1 << (n - 2))
	var scale := 1.0 / _pi_gap(span, span * 0.5)
	for k in range(n - 2, n + 1):
		var d := PI / float(1 << k)
		var line := PackedVector2Array()
		for i in range(0, 129):
			var phi := span * (2.0 * i / 128.0 - 1.0)
			var g := _pi_gap(d, fposmod(phi, d))
			if k == n:
				g = lerpf(_pi_gap(2.0 * d, fposmod(phi, 2.0 * d)), g, e)
			line.append(Vector2(left + w * i / 128.0, origin.y + g * scale * h))
		var age := float(n - k) - (1.0 - e if k < n else 0.0)
		draw_polyline(line, Large._age_ink(age), 2.0 if age < 1.0 else 1.2, true)

# Fixed slab size: slab k is unit/k (or unit/√k) thick, stacked on a fixed base
# and let to grow upward without bound. Slabs thinner than a pixel merge into
# one band; the tip glows on each tap.
func _draw_stack(now: int, before: int, e: float, root: bool) -> void:
	if now == 0:
		return
	var unit := clampf(size.y * 0.16, 14.0, 40.0)
	var top := -stack_headroom
	var width := _stack_width()
	var x := center - width / 2
	var animating := before < now and e < 1.0
	var done := now - 1 if animating else now
	var y := float(base_y)
	var k := 1
	while k <= done and y > top:
		var t := unit / (sqrt(float(k)) if root else float(k))
		if t < 1.0:
			break
		var c := DIM.lerp(INK, clampf(1.0 - float(done - k) / 12.0, 0.0, 1.0))
		if k % 2 == 0:
			c = c.darkened(0.12)
		y -= t
		_slab(Rect2(x, y, width, t - (1.0 if t >= 4.0 else 0.0)), c, top)
		k += 1
	if k <= done and y > top:
		var band := unit * (_sum(done, root) - _sum(k - 1, root))
		y -= band
		_slab(Rect2(x, y, width, band), DIM.lerp(INK, 0.35), top)
	if animating:
		var grown := unit / (sqrt(float(now)) if root else float(now)) * e
		y -= grown
		_slab(Rect2(x, y, width, grown), WHITE.lerp(INK, e), top)
	var flare := (1.0 - e) * width * 0.35
	draw_line(Vector2(x - flare, y), Vector2(x + width + flare, y), Color(INK.lerp(WHITE, 1.0 - e), Early.edge_fade(y, top, INF, 2.5 * pitch)), 1.5)

# A stack that outgrows the play screen fades out toward the top edge instead of being cut by it.
func _slab(r: Rect2, color: Color, top: float) -> void:
	Early.fade_rect(self, r, color, top, INF, 2.5 * pitch)

# Only for screen geometry: integrate the tail at cell midpoints. Work is
# bounded even if a player spends the entire session in one series.
func _sum(n: int, root: bool) -> float:
	var terms := mini(n, 96)
	var total := 0.0
	for k in range(1, terms + 1):
		total += 1.0 / (sqrt(float(k)) if root else float(k))
	if n > terms:
		if root:
			total += 2.0 * (sqrt(n + 0.5) - sqrt(terms + 0.5))
		else:
			total += log((n + 0.5) / (terms + 0.5))
	return total
