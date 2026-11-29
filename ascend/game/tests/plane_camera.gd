extends SceneTree
# Run with a native rendering driver: godot --path ascend/game --script res://tests/plane_camera.gd

const Early = preload("res://early_patterns.gd")
const MAX_STEP := 0x7fffffffffffffff

class PlaneDrawing extends Control:
	var step := 0

	func _draw() -> void:
		Early.draw(self, "plane_partitions", step, step, 1.0, Rect2(Vector2.ZERO, size))

var viewport: SubViewport
var plane: PlaneDrawing
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("The plane camera test needs native rendering.")
		quit(2)
		return
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	viewport = SubViewport.new()
	viewport.size = Vector2i(560, 192)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	plane = PlaneDrawing.new()
	plane.position = Vector2(18, 12)
	viewport.add_child(plane)
	await _check_view(Vector2(520, 156), 20)
	await _check_view(Vector2(260, 67), 12)
	await _check_view(Vector2(94, 44), 7)
	print("Plane camera: three native sizes, %d failures" % failures)
	quit(int(failures > 0))

func _check_view(size: Vector2, capacity: int) -> void:
	plane.size = size
	var whole := await _frame(_tetra(capacity) - 3)
	var clipped := await _frame(_tetra(capacity + 1) - 3)
	var late := await _frame(_tetra(200) - 3)
	var bounds := whole.get_used_rect()
	_check(bounds.has_area() and clipped.get_used_rect() == bounds and late.get_used_rect() == bounds,
		"%s: full partition and later top slices share the same origin and scale" % size)
	var expected_axis := int(plane.position.x + size.x * 0.5)
	_check(absi(bounds.get_center().x - expected_axis) <= 1, "%s: fixed horizontal axis is centered" % size)
	var visible := await _frame(_tetra(200) - 2)
	_check(visible.get_data() != late.get_data(), "%s: a new apex cube is visible" % size)
	var hidden := await _frame(_tetra(200) + capacity)
	var next_hidden := await _frame(_tetra(200) + capacity + 1)
	_check(hidden.get_data() == next_hidden.get_data(), "%s: offscreen cubes leave the visible slice alone" % size)
	var limit := await _frame(MAX_STEP)
	var area := Rect2i(plane.get_rect())
	for frame in [whole, clipped, late, visible, hidden, limit]:
		_check(frame.get_used_rect().has_area() and area.encloses(frame.get_used_rect()),
			"%s: visible geometry stays within the diagram, including at the signed step limit" % size)

func _frame(step: int) -> Image:
	plane.step = step
	plane.queue_redraw()
	await process_frame
	RenderingServer.force_draw(false)
	return viewport.get_texture().get_image()

@warning_ignore("integer_division")
func _tetra(n: int) -> int:
	return n * (n + 1) * (n + 2) / 6

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", message)
