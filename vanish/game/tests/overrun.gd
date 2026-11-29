extends SceneTree
# Run with a rendering driver: godot --path vanish/game --script res://tests/overrun.gd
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
		var expanding_grid := id in ["triangular", "rule90"]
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
		if id == "golomb":
			await _check_golomb_tape(series, goal)
		if id in ["fib", "lattice_circle", "graphs"]:
			await _check_visible_tap(series, goal, 2, id)
		if series >= 19:
			await _check_visible_tap(series, goal, 1, id)
		if id == "wave":
			await _check_visible_tap(series, goal, 7, "wave cursor")
		if id == "triangular":
			await _check_fixed_grid(series, goal, 1, 10, 3)
			await _check_grid_tap(series, goal, 14, false)
			await _check_grid_tap(series, goal, 15, true)
			await _check_triangle_camera(series, goal)
		if id == "rule90":
			await _check_fixed_grid(series, goal, 0, 8, 8)
			await _check_grid_tap(series, goal, 9, false)
			await _check_grid_tap(series, goal, 18, false)
			await _check_rule90_camera(series, goal)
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
	var expanding_grid := id in ["triangular", "rule90"]
	if expanding_grid:
		bounds = bounds.grow_individual(roundi(tower.grid_side_room), roundi(tower.stack_headroom), roundi(tower.grid_side_room), 0)
		if n >= 1000 and Time.get_ticks_msec() - started > 1000:
			_fail(badge, "the four native frames exceeded the one-second overrun budget")
		if n == 1000 and drawn.position.y >= int(tower.position.y):
			_fail(badge, "an overrun grid must reach above the original Tower bounds")
	if not bounds.encloses(drawn):
		_fail(badge, "paint overflows its allowed bounds: %s" % drawn)
	var before_ink := settled.get_used_rect() if expanding_grid else initial.get_used_rect()
	var after_ink := finished.get_used_rect() if expanding_grid else final.get_used_rect()
	if before_ink.size.x < 2 or before_ink.size.y < 2 or after_ink.size.x < 2 or after_ink.size.y < 2:
		_fail(badge, "settled motif is empty")
	# A true mathematical plateau or subpixel increment can share a settled frame.
	var steady := finished.get_data() == idle.get_data() if expanding_grid else final.get_data() == idle.get_region(region).get_data()
	if not steady:
		_fail(badge, "the motif changes after settling with no input")

func _check_fixed_grid(series: int, goal: int, first: int, later: int, added_rows: int) -> void:
	var id := Growth.key(series)
	tower.show_progress(series, first, goal)
	_settle_tap()
	var seed := await _frame()
	var foundation := seed.get_used_rect()
	tower.show_progress(series, later, goal)
	_settle_tap()
	var grown := await _frame()
	var grown_bounds := grown.get_used_rect()
	if foundation.size != Vector2i(9, 9):
		_fail(id, "foundation is a single native 9×9 cell: %s" % foundation)
	if grown_bounds.position.y != foundation.position.y - added_rows * 12 or grown_bounds.end.y != foundation.end.y:
		_fail(id, "rows rise in 12 px steps while the foundation stays at its original height")
	var patch := foundation.grow(1)
	if grown.get_region(patch).get_used_rect() != seed.get_region(patch).get_used_rect():
		_fail(id, "the existing cell moves or changes size as rows grow")

func _check_grid_tap(series: int, goal: int, step: int, burst: bool) -> void:
	var badge := "%s at %d" % [Growth.key(series), step]
	tower.show_progress(series, step - 1, goal)
	_settle_tap()
	var before := await _frame()
	tower.show_progress(series, step, goal)
	tower.paint_time = float(tower.call("_tap_ms")) * 0.23
	var during := await _frame()
	tower.paint_time = -1.0
	_settle_tap()
	var after := await _frame()
	var earlier := before.get_data()
	var transient := during.get_data()
	var settled := after.get_data()
	if earlier == settled:
		_fail(badge, "the settled frame must show the newly placed cell or row")
	if transient == earlier or transient == settled:
		_fail(badge, "a native mid-frame must differ from both settled states")
	var changes_prior_cells := false
	var paints_outside := false
	for i in range(0, settled.size(), 4):
		if earlier[i + 3] > 0 and (
			transient[i] != settled[i] or transient[i + 1] != settled[i + 1] or
			transient[i + 2] != settled[i + 2] or transient[i + 3] != settled[i + 3]
		):
			changes_prior_cells = true
		if transient[i + 3] > 0 and settled[i + 3] == 0:
			paints_outside = true
	if (changes_prior_cells or paints_outside) != burst:
		_fail(badge, "only a triangular row completion can animate beyond its newly added cell")

func _check_triangle_camera(series: int, goal: int) -> void:
	for fixture: Array in [[1, 1, 1], [2, 2, 1], [3, 2, 2], [3120, 79, 39], [3160, 79, 79], [3200, 80, 40], [3240, 80, 80]]:
		var step: int = fixture[0]
		var row: int = fixture[1]
		var placed: int = fixture[2]
		var image := await _grid_frame(series, goal, step)
		var center := roundi(tower.get_rect().get_center().x)
		var y := image.get_used_rect().position.y + 4
		for x in range(-240, 241, 6):
			var column := (x + (row - 1) * 6) / 12.0
			var cell := int(column)
			var center_cell := (row - 1) >> 1
			var symmetric := absi(cell - center_cell) <= ((placed - 1) >> 1)
			var next_right := placed % 2 == 0 and cell == center_cell + (placed >> 1)
			var expected := column == float(cell) and cell >= 0 and cell < row and (symmetric or next_right)
			if _painted(image, center + x, y) != expected:
				_fail("triangular %d" % step, "row %d is not centered or its half grows from the wrong side at x=%d" % [row, x])
				break
		if step == 3160 or step == 3240:
			_check_camera_headroom(image, "triangular %d" % step)
	# The next square in this very wide row remains outside the viewport.
	# Its addition must not slide any visible column, even during the click.
	var prior := await _grid_frame(series, goal, 3151)
	tower.show_progress(series, 3152, goal)
	tower.paint_time = float(tower.call("_tap_ms")) * 0.52
	var during := await _frame()
	tower.paint_time = -1.0
	_settle_tap()
	var after := await _frame()
	if prior.get_data() != during.get_data() or prior.get_data() != after.get_data():
		_fail("triangular 3151→3152", "an offscreen square must leave all visible columns fixed through the animation")

func _check_rule90_camera(series: int, goal: int) -> void:
	var original_position := tower.position
	var original_size := tower.size
	for width in [516.0, 608.0]:
		tower.position.x = 80.0 if width > 516.0 else original_position.x
		tower.size.x = width
		var center := roundi(tower.get_rect().get_center().x)
		var power := 1 << 62
		var limit := 0x7fffffffffffffff
		# The successor rows here have no cells anywhere near the center.
		# Pair each step with the known generation at the top of the drawing.
		for fixture: Array in [
			[0, 0], [1, 1], [2, 2], [63, 63], [64, 63], [65, 63],
			[1023, 1023], [1024, 1023], [1025, 1023], [1000000, 524287],
			[power - 1, power - 1], [power, power - 1], [power + 1, power - 1],
			[limit - 2, limit - 2], [limit - 1, limit - 1], [limit, limit],
		]:
			var step: int = fixture[0]
			var newest_visible: int = fixture[1]
			var image := await _grid_frame(series, goal, step)
			var top := image.get_used_rect().position.y
			var reach := mini(4, newest_visible)
			for offset in range(reach + 1):
				var row := newest_visible - offset
				for column in range(-20, 21):
					var expected := _rule90_lit(row, column)
					if _painted(image, center + column * 12, top + offset * 12 + 4) != expected:
						_fail("rule90 %d at %d px" % [step, int(width)], "visible row %d differs from centered Pascal parity at x=%d" % [row, column])
						break
			if step >= 63:
				_check_camera_headroom(image, "rule90 %d at %d px" % [step, int(width)])
	tower.position = original_position
	tower.size = original_size

func _rule90_lit(row: int, column: int) -> bool:
	if row < 0 or ((row ^ column) & 1) != 0:
		return false
	var j := (row >> 1) + ((column + (row & 1)) >> 1)
	return j >= 0 and j <= row and (row & j) == j

func _check_camera_headroom(image: Image, badge: String) -> void:
	var top := image.get_used_rect().position.y
	var viewport_top := tower.position.y - tower.stack_headroom
	if top <= viewport_top + 12.0:
		_fail(badge, "a tall grid jams its latest visible row against the top")

func _grid_frame(series: int, goal: int, step: int) -> Image:
	tower.show_progress(series, step, goal)
	_settle_tap()
	return await _frame()

func _painted(image: Image, x: int, y: int) -> bool:
	return image.get_pixel(x, y).a > 0.5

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

func _check_golomb_tape(series: int, goal: int) -> void:
	var area: Rect2 = tower.call("_area")
	var cell_width := clampf(floorf(area.size.x / 12.0), 24.0, 44.0)
	var slots := clampi(floori(area.size.x / cell_width), 1, 12)
	tower.show_progress(series, 1, goal)
	_settle_tap()
	var second := await _frame()
	var at_two := _tape_height(second, area, cell_width, slots, 1, 2)
	tower.show_progress(series, 2, goal)
	var moving_third := await _frame()
	_settle_tap()
	var third := await _frame()
	if second.get_data() == third.get_data():
		_fail("golomb read head", "the highlight must move to the next equal term")
	if Growth.value(series, 1) != "2" or Growth.value(series, 2) != "2" or at_two < 10:
		_fail("golomb cells 2 and 3", "adjacent equal values must appear on the fixed tape")
	for index in [2, 3]:
		if _tape_height(moving_third, area, cell_width, slots, 2, index) != at_two or _tape_height(third, area, cell_width, slots, 2, index) != at_two:
			_fail("golomb index %d" % index, "equal adjacent cells stay full-height in the same fixed window as the head advances")

	var before := slots + 6
	var shared_index := before
	tower.show_progress(series, before, goal)
	_settle_tap()
	var before_scroll := await _frame()
	var old_height := _tape_height(before_scroll, area, cell_width, slots, before, shared_index)
	tower.show_progress(series, before + 1, goal)
	# Sample the same index at its final x, once the horizontal scroll is complete.
	_settle_tap()
	var after_scroll := await _frame()
	var new_height := _tape_height(after_scroll, area, cell_width, slots, before + 1, shared_index)
	if old_height < 10 or new_height != old_height:
		_fail("golomb index %d" % shared_index, "the same cell must retain its height when the tape scrolls")
	print("Golomb tape: cells 2 and 3 %d px; scrolling cell %d %d→%d px" % [at_two, shared_index, old_height, new_height])

func _tape_height(image: Image, area: Rect2, cell_width: float, slots: int, step: int, index: int) -> int:
	var hi := step + 1 + mini(3, slots - 1)
	var lo := maxi(1, hi - slots + 1)
	var x := int(tower.position.x + area.get_center().x + (index - lo + 0.25 - slots / 2.0) * cell_width)
	var top := roundi(tower.position.y + area.get_center().y - minf(54.0, area.size.y * 0.60) / 2.0) - 2
	var bottom := roundi(tower.position.y + area.get_center().y + minf(54.0, area.size.y * 0.60) / 2.0) + 2
	var height := 0
	for y in range(top, bottom):
		height += int(image.get_pixel(x, y).a > 0.5)
	return height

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
