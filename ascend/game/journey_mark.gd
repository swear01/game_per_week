extends Control

# A square bipyramid turning slowly about its vertical axis. The rim is traced
# first, then the facets; the final seam closes at Ascend.
const POINTS := [Vector3(0.0, -0.46, 0.0), Vector3(1.0, -0.08, 0.0), Vector3(0.0, -0.08, 1.0), Vector3(-1.0, -0.08, 0.0), Vector3(0.0, -0.08, -1.0), Vector3(0.0, 0.46, 0.0)]
const EDGES := [Vector2i(1, 2), Vector2i(2, 3), Vector2i(3, 4), Vector2i(4, 1), Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3), Vector2i(0, 4), Vector2i(5, 1), Vector2i(5, 2), Vector2i(5, 3), Vector2i(5, 4)]
const BEFORE_FINISH := 7.0 / 8.0
const TILT := 0.32 # radians the camera looks down on the rim
const TURN := 0.45 # radians per second

var spin := true:
	set(value):
		spin = value
		set_process(spin and is_visible_in_tree())
var angle := 0.6

var progress := 0.0:
	set(value):
		progress = clampf(value, 0.0, 1.0)
		queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_READY:
		set_process(spin and is_visible_in_tree())

func _process(delta: float) -> void:
	angle = fmod(angle + TURN * delta, TAU)
	queue_redraw()

func _project(p: Vector3) -> Vector3:
	var turned := Vector3(p.x * 0.41, p.y, p.z * 0.41).rotated(Vector3.UP, angle).rotated(Vector3.RIGHT, TILT)
	return Vector3(0.5 + turned.x, 0.5 + turned.y, turned.z) # z > 0 faces the viewer

func _draw() -> void:
	var traced := progress * EDGES.size()
	var stroke := clampf(size.x * 0.018, 1.2, 3.0)
	for i in EDGES.size():
		var a := _project(POINTS[EDGES[i].x])
		var b := _project(POINTS[EDGES[i].y])
		var near := clampf(0.5 + (a.z + b.z) * 0.9, 0.25, 1.0) # back edges recede
		var start := Vector2(a.x, a.y) * size
		var end := Vector2(b.x, b.y) * size
		draw_line(start, end, Color("#464033", near), stroke, true)
		var part := clampf(traced - i, 0.0, 1.0)
		if part > 0.0:
			draw_line(start, start.lerp(end, part), Color("#e4cfa0", near), stroke * lerpf(0.7, 1.0, near), true)
	var apex := _project(POINTS[0])
	draw_circle(Vector2(apex.x, apex.y) * size, stroke * 1.2, Color("#f0eee6"), true, -1, true)
