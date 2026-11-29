extends SceneTree
# Run with a rendering driver: godot --path ascend/game --script res://tests/overrun.gd
# Add -- followed by series keys (for example: -- partitions plane_partitions) to narrow the scan.

const Growth = preload("res://growth.gd")
const Run = preload("res://run.gd")

class AnimatedTower:
	extends "res://tower.gd"

	var paint_time := -1.0

	func _reduced() -> bool:
		return false

	func _progress() -> float:
		return paint_time if paint_time >= 0.0 else super._progress()

var surface: SubViewport
var tower: AnimatedTower
var failures := 0
var sampled := 0
var leaps := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("The overrun check needs an actual rendering driver.")
		quit(2)
		return
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	surface = SubViewport.new()
	surface.size = Vector2i(760, 420)
	surface.transparent_bg = true
	surface.disable_3d = true
	surface.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(surface)
	tower = AnimatedTower.new()
	tower.position = Vector2(122, 100)
	tower.size = Vector2(516, 176)
	surface.add_child(tower)
	# Expose actual coordinates instead of letting the product's scissor hide overflows.
	tower.clip_contents = false
	var filters := OS.get_cmdline_user_args()
	for series in Growth.count():
		var id := Growth.key(series)
		if not filters.is_empty() and not filters.has(id):
			continue
		var goal := Growth.budget(series)
		var expanding_grid := id in ["harmonic", "inverse_sqrt", "golomb", "log_add", "triangular", "rule90", "primes"]
		tower.stack_headroom = 76.0 if expanding_grid else 0.0
		tower.grid_side_room = 64.0 if expanding_grid else 0.0
		var samples := [maxi(0, goal - 1), goal + 1, 1000, 20000, 1000000]
		if id == "plane_partitions":
			# First few cubes of a new diagonal after Tetrahedral(200).
			samples.append(1353401)
		for n in samples:
			await _check_tap(series, id, n, goal)
		if id == "harmonic" or id == "inverse_sqrt":
			await _check_stack_baseline(series, id, goal)
		if id in ["fib", "lattice_circle", "graphs"]:
			await _check_visible_tap(series, goal, 2, id)
		if series >= 19:
			await _check_visible_tap(series, goal, 1, id)
		if series + 1 < Growth.count():
			await _check_leap(series, id)
	if sampled == 0:
		printerr("No matching series.")
	print("Overrun: %d taps, %d leaps, %d failures" % [sampled, leaps, failures])
	quit(0 if failures == 0 and sampled > 0 else 1)

func _check_tap(series: int, id: String, n: int, goal: int) -> void:
	sampled += 1
	var started := Time.get_ticks_msec()
	var run := Run.new()
	run.stage = series
	run.step = n
	tower.show_progress(run.stage, run.step, goal)
	_settle_tap()
	var settled := await _frame()
	var area: Rect2 = tower.call("_area")
	area.position += tower.position
	var region := Rect2i(area)
	var initial := settled.get_region(region)

	run.grow()
	tower.show_progress(run.stage, run.step, goal)
	# Advance the tap clock to cover the transient without a real-time delay for each case.
	tower.set("_started", Time.get_ticks_msec() - roundi(float(tower.call("_tap_ms")) * 0.30))
	var during := await _frame()
	_settle_tap()
	var finished := await _frame()
	var final := finished.get_region(region)
	var idle := await _frame()
	var badge := "%s %d→%d" % [id, n, n + 1]
	if run.stage != series or run.step != n + 1 or tower.step != n + 1:
		_fail(badge, "one growth input must advance the model and renderer exactly once")

	var drawn := settled.get_used_rect().merge(during.get_used_rect()).merge(finished.get_used_rect())
	var bounds := Rect2i(tower.get_rect())
	var expanding_grid := id in ["harmonic", "inverse_sqrt", "golomb", "log_add", "triangular", "rule90", "primes"]
	if expanding_grid:
		bounds = bounds.grow_individual(roundi(tower.grid_side_room), roundi(tower.stack_headroom), roundi(tower.grid_side_room), 0)
		if n >= 1000 and Time.get_ticks_msec() - started > 1000:
			_fail(badge, "the four native frames exceeded the one-second overrun budget")
		if n == 1000 and drawn.position.y >= int(tower.position.y):
			_fail(badge, "an overrun grid must reach above the original Tower bounds")
		# Stacks may keep growing behind the balance up to the window's top edge.
		bounds = bounds.merge(Rect2i(bounds.position.x, 0, bounds.size.x, 1))
	bounds = bounds.grow(4) # stroke antialiasing
	# pi and wave are camera crops that the product clips to the Tower on purpose.
	if id not in ["pi", "wave"] and not bounds.encloses(drawn):
		_fail(badge, "paint %s overflows its allowed bounds %s" % [drawn, bounds])
	# Content that runs past the top or bottom must fade out there, never end on a hard edge.
	# Exempt: pi and wave are camera crops; sandpile's base row sits on the area floor on purpose, not as overflow.
	if id not in ["pi", "wave", "sandpile"] and series >= 14:
		for frame in [settled, during, finished]:
			_check_soft_edges(badge, frame, Rect2i(area), false)
	if id in ["harmonic", "inverse_sqrt", "golomb"]:
		for frame in [settled, during, finished]:
			_check_soft_edges(badge, frame, Rect2i(Rect2(area.position.x - tower.grid_side_room, tower.position.y - tower.stack_headroom, area.size.x + 2.0 * tower.grid_side_room, 1.0)), true)
	var before_ink := settled.get_used_rect() if expanding_grid else initial.get_used_rect()
	var after_ink := finished.get_used_rect() if expanding_grid else final.get_used_rect()
	if before_ink.size.x < 2 or before_ink.size.y < 2 or after_ink.size.x < 2 or after_ink.size.y < 2:
		_fail(badge, "settled motif is empty")
	# A true mathematical plateau or subpixel increment can share a settled frame.
	var steady := finished.get_data() == idle.get_data() if expanding_grid else final.get_data() == idle.get_region(region).get_data()
	if not steady:
		_fail(badge, "the motif changes after settling with no input")

# Opaque ink (any colour, dark seams included) on the outermost rows means something was cut by a line; a fade leaves them transparent.
func _check_soft_edges(badge: String, frame: Image, area: Rect2i, top_only: bool) -> void:
	var rows := [area.position.y + 1]
	if top_only:
		rows.append_array(range(area.position.y + 2, area.position.y + 6)) # Seams repeat every 5 px.
	else:
		rows.append(area.end.y - 2)
	for y in rows:
		if y < 0 or y >= frame.get_height():
			continue
		for x in range(maxi(area.position.x + 2, 0), mini(area.end.x - 2, frame.get_width())):
			var c := frame.get_pixel(x, y)
			if c.a > 0.6:
				_fail(badge, "hard top/bottom cut at (%d, %d) %s: fade it instead" % [x, y, c])
				return

func _check_stack_baseline(series: int, id: String, goal: int) -> void:
	tower.show_progress(series, 20, goal)
	_settle_tap()
	var first := await _frame()
	var width: int = tower.call("_stack_width")
	var left := int(tower.position.x) + tower.center - (width >> 2)
	var bottom := int(tower.position.y) + tower.base_y - 2
	var stack := first.get_region(Rect2i(left, int(tower.position.y), width >> 1, tower.base_y - 2))
	var height := floori(float(stack.get_used_rect().size.y) * 0.7)
	if height < 16:
		_fail(id, "lower-stack sample must contain several existing layers")
		return
	var lower_layers := Rect2i(left, bottom - height, width >> 1, height)
	var baseline := first.get_region(lower_layers).get_data()
	var samples := [21, 1000, 1000000] if goal == 20 else [21, goal + 1, 1000, 1000000]
	for n in samples:
		tower.show_progress(series, n - 1, goal)
		_settle_tap()
		tower.show_progress(series, n, goal)
		tower.set("_started", Time.get_ticks_msec() - roundi(float(tower.call("_tap_ms")) * 0.30))
		var moving := await _frame()
		_settle_tap()
		var settled := await _frame()
		if moving.get_region(lower_layers).get_data() != baseline or settled.get_region(lower_layers).get_data() != baseline:
			_fail("%s %d" % [id, n], "previous lower layers move or rescale as the new layer arrives")

func _check_visible_tap(series: int, goal: int, step: int, badge: String) -> void:
	tower.show_progress(series, step - 1, goal)
	_settle_tap()
	var before := await _frame()
	tower.show_progress(series, step, goal)
	tower.paint_time = float(tower.call("_tap_ms")) * 0.25
	var during := await _frame()
	tower.paint_time = -1.0
	_settle_tap()
	var final := await _frame()
	var intermediate := during.get_data()
	if intermediate == before.get_data() or intermediate == final.get_data():
		_fail(badge, "a native mid-frame must differ from both settled states")

func _check_leap(series: int, id: String) -> void:
	leaps += 1
	var run := Run.new()
	run.stage = series
	run.step = run.target()
	tower.show_progress(run.stage, run.step, run.target())
	_settle_tap()
	await _frame()
	run.advance()
	tower.show_progress(run.stage, run.step, run.target())
	if run.stage != series + 1 or run.step != 0 or tower.series != run.stage or tower.step != 0:
		_fail(id, "leap must start the next series at step zero")
	if tower.is_processing():
		_fail(id, "leaps should show the destination immediately")
	var early := await _frame()
	_settle_tap()
	var settled := await _frame()
	if early.get_data() != settled.get_data():
		_fail(id, "destination changes with no growth input")
	if series == 0 and settled.get_used_rect().has_area():
		_fail(id, "zero harmonic terms should leave the diagram empty")

func _settle_tap() -> void:
	tower.set("_started", Time.get_ticks_msec() - 1000)
	tower._process(0.0)

func _frame() -> Image:
	await process_frame
	RenderingServer.force_draw(false)
	return surface.get_texture().get_image()

func _fail(badge: String, reason: String) -> void:
	failures += 1
	printerr("FAIL ", badge, ": ", reason)
