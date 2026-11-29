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

# Curvature microscope: the view is pinned to the top vertex of the circle and
# magnified by X sideways and X² vertically, which maps a circle's parabolic
# neighbourhood onto itself. The polygon gap therefore stays visible while the
# edges stay a readable length. Magnification grows 1.7× per tap, then locks to
# the exact self-similar 2× so the gap stops shrinking.
const PI_ZOOM := 1.7
const PI_LOCK := 5.0

func _pi_zoom(m: float) -> float:
	var t := maxf(m - 1.0, 0.0)
	return pow(PI_ZOOM, minf(t, PI_LOCK)) * pow(2.0, maxf(t - PI_LOCK, 0.0))

func _pi_point(origin: Vector2, radius: float, zoom: float, phi: float) -> Vector2:
	var s := sin(phi * 0.5)
	return origin + Vector2(zoom * radius * sin(phi), zoom * zoom * radius * 2.0 * s * s)

func _draw_circle(now: int, before: int, e: float) -> void:
	var area := _area()
	var radius := minf(area.size.x * 0.36, area.size.y * 0.46)
	var origin := Vector2(area.get_center().x, area.get_center().y - radius)
	var n := mini(now, 30)
	var animating := before < now and now <= 30 and e < 1.0
	var zoom := _pi_zoom(n - 1.0 + e if animating else float(n))
	var sides := 2 << n
	var step_angle := TAU / sides
	var limit_x := minf(1.0, area.size.x / (2.0 * zoom * radius))
	var limit_y := minf(1.0, sqrt(maxf(size.y - origin.y, 1.0) / (2.0 * zoom * zoom * radius)))
	var phi_max := PI if zoom * radius <= area.size.x * 0.5 else asin(limit_x)
	phi_max = minf(phi_max, 2.0 * asin(limit_y))
	var arc := PackedVector2Array()
	for j in range(-64, 65):
		arc.append(_pi_point(origin, radius, zoom, phi_max * j / 64.0))
	draw_polyline(arc, OUTLINE, 1.2, true)
	var imax := mini(floori(phi_max / step_angle) + 1, sides / 2)
	imax = mini(imax, 90)
	var older := PackedVector2Array()
	var newer := PackedVector2Array()
	for i in range(-imax, imax + 1):
		var p: Vector2 = _pi_point(origin, radius, zoom, step_angle * i)
		if i % 2 != 0 and animating:
			var mid: Vector2 = (_pi_point(origin, radius, zoom, step_angle * (i - 1)) + _pi_point(origin, radius, zoom, step_angle * (i + 1))) * 0.5
			p = mid.lerp(p, e)
		if i % 2 == 0:
			older.append(p)
		newer.append(p)
	if older.size() > 1 and n > 0:
		draw_polyline(older, DIM, 1.4, true)
	draw_polyline(newer, INK, 2.2, true)
	for i in range(-imax, imax + 1):
		draw_circle(newer[i + imax], 3.0 if i % 2 != 0 else 2.0, WHITE if i % 2 != 0 else DIM, true, -1.0, true)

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
