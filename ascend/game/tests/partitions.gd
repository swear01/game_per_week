extends SceneTree
# Native rendering: godot --path ascend/game --script res://tests/partitions.gd

const Growth = preload("res://growth.gd")
const Early = preload("res://early_patterns.gd")

class Diagram extends Control:
	var step := 0
	var previous := 0
	var phase := 1.0

	func _draw() -> void:
		Early.draw(self, "partitions", step, previous, phase, Rect2(Vector2.ONE * 2, size - Vector2.ONE * 4))

var failures := 0
var surface: SubViewport
var diagram: Diagram

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Partition frames require a native rendering driver.")
		quit(2)
		return
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var stage := 0
	for i in range(Growth.count()):
		if Growth.key(i) == "partitions":
			stage = i
			break
	_check(Growth.value(stage, 0) == "3" and Growth.value(stage, 1) == "5", "partition count grows from 3 to 5")

	surface = SubViewport.new()
	surface.transparent_bg = true
	surface.disable_3d = true
	surface.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(surface)
	diagram = Diagram.new()
	surface.add_child(diagram)
	for dimensions: Vector2i in [Vector2i(600, 150), Vector2i(350, 72)]:
		surface.size = dimensions
		diagram.size = Vector2(dimensions)
		var first := await _frame(0, 0, 1.0)
		var mid := await _frame(1, 0, 0.7)
		var last := await _frame(1, 0, 1.0)
		var idle := await _frame(1, 1, 1.0)
		var late := await _frame(999997, 999996, 1.0)
		var scope := " at " + str(dimensions)
		_check(first.get_data() != last.get_data(), "a tap leaves a different resting frame" + scope)
		_check(mid.get_data() != last.get_data(), "the new bricks move before settling" + scope)
		_check(last.get_data() == idle.get_data(), "stopping leaves the settled frame fixed" + scope)
		for frame in [first, mid, last, idle, late]:
			var bounds: Rect2i = frame.get_used_rect()
			_check(bounds.has_area() and Rect2i(Vector2i.ONE, dimensions - Vector2i.ONE * 2).encloses(bounds),
				"the diagram is visible and inside the drawing area" + scope)
	print("Partition renderer: two viewport sizes, %d failures" % failures)
	quit(int(failures > 0))

func _frame(step: int, previous: int, phase: float) -> Image:
	diagram.step = step
	diagram.previous = previous
	diagram.phase = phase
	diagram.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	return surface.get_texture().get_image()

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr(message)
