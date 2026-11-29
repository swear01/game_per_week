extends SceneTree
# Headless: godot --headless --path ascend/game -s tests/rule90.gd
# The Rule 90 stage shows the whole triangle: check the camera keeps it in the area and that every paint path runs.

const Early = preload("res://early_patterns.gd")
const Growth = preload("res://growth.gd")
const MAX_STEP := 0x7fffffffffffffff

class Drawing extends Control:
	var now := 0
	var before := 0
	var e := 1.0
	var painted := 0

	func _draw() -> void:
		Early.rule90(self, now, before, e, Rect2(Vector2.ZERO, size))
		painted += 1

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for size: Vector2 in [Vector2(640, 430), Vector2(320, 220), Vector2(94, 60)]:
		var a := Rect2(Vector2(-20, -76), size)
		var room := Early._rule90_floor(a) - a.position.y
		var last := INF
		for n in [0, 1, 5, 16, 35, 36, 71, 127, 128, 1000, 1000000, MAX_STEP]:
			var pitch := Early._rule90_pitch(float(n), a)
			var rows := float(n) + 1.0
			_check(pitch > 0.0 and pitch <= Early.GRID_PITCH and pitch <= last, "%s row %d: pitch never grows" % [size, n])
			_check(rows * pitch <= room - 2.0 * Early.GRID_PITCH, "%s row %d: the apex stays below the top margin" % [size, n])
			_check(rows * pitch <= a.size.x - Early.GRID_PITCH, "%s row %d: the widest row fits sideways" % [size, n])
			last = pitch
		_check(Early._rule90_pitch(3.0, Rect2(0, 0, 640, 430)) == Early.GRID_PITCH, "early rows keep the grid pitch")
	# A tap's survivors are the new row: 2^popcount cells, which is what the balance gains.
	for n in range(1, 300):
		var born := 0
		var parent := n - 1
		while true:
			for side: int in [-1, 1]:
				var target := (2 * parent - (n - 1) + side + n) >> 1
				born += int((n & target) == target)
			if parent == 0:
				break
			parent = (parent - 1) & (n - 1)
		if born != Growth._rule90_total(n) - Growth._rule90_total(n - 1):
			_check(false, "row %d: split-and-cancel must leave the row's lit cells" % n)
	var drawing := Drawing.new()
	drawing.size = Vector2(640, 430)
	root.add_child(drawing)
	var frames := 0
	for n in [0, 1, 2, 35, 36, 71, 107, 108, 255, 256, 1000, 1000000, MAX_STEP]:
		for e in [1.0, 0.0, 0.3, 0.99]:
			drawing.now = n
			drawing.before = n if e == 1.0 or n == 0 else n - 1
			drawing.e = e
			drawing.queue_redraw()
			await process_frame
			frames += 1
	await process_frame
	_check(drawing.painted >= frames, "every sampled frame painted (%d of %d)" % [drawing.painted, frames])
	print("Rule 90: %d failures" % failures)
	quit(int(failures > 0))

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", label)
