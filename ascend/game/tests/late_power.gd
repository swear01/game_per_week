extends SceneTree

const Large = preload("res://large_patterns.gd")
const Tower = preload("res://tower.gd")
const Growth = preload("res://growth.gd")

class Canvas extends Control:
	var key := ""
	var n := 0
	var e := 1.0
	var drawn := 0

	func _draw() -> void:
		drawn += 1
		Large.draw(self, key, n, e, Rect2(6, 4, size.x - 12, size.y - 10))

func _initialize() -> void:
	var canvas := Canvas.new()
	canvas.size = Vector2(640, 300)
	root.add_child(canvas)
	var keys := ["square", "growing_power", "tower", "tower_double", "tower_in_tower",
		"triple", "quadruple", "quintuple", "sextuple", "variable_arrows"]
	var ok := true
	for key in keys:
		for n in [0, 1, 2, 3, 5, 6, 7, 1000, 1000000000, 4611686018427387904]:
			for e in [0.0, 0.3, 0.7, 1.0]:
				canvas.key = key
				canvas.n = n
				canvas.e = e
				canvas.queue_redraw()
				await process_frame
	# Real UI path: rapid taps in each stage, then reduced motion.
	var tower := Tower.new()
	root.add_child(tower)
	tower.size = Vector2(640, 300)
	for stage in range(19, 29):
		tower.show_progress(stage, 0, 78)
		for count in range(1, 8):
			tower.show_progress(stage, count, 78)
			await process_frame
		ok = ok and tower.is_processing() and tower._tap_ms() > 130.0
		tower.show_progress(stage, 1000000, 78)
		tower.show_progress(stage, 1000001, 78)
		await process_frame
	ok = ok and canvas.drawn >= 400
	print("Ascend: late power motion OK" if ok else "late power motion FAILED")
	quit(0 if ok else 1)
