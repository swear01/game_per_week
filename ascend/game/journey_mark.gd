extends Control

# Trace the perimeter, then the facets. The final seam closes at Vanish.
const POINTS := [Vector2(0.50, 0.05), Vector2(0.09, 0.42), Vector2(0.50, 0.95), Vector2(0.91, 0.42), Vector2(0.50, 0.48)]
const EDGES := [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3), Vector2i(3, 0), Vector2i(1, 4), Vector2i(4, 3), Vector2i(0, 4), Vector2i(4, 2)]
const BEFORE_FINISH := 7.0 / 8.0

var progress := 0.0:
	set(value):
		progress = clampf(value, 0.0, 1.0)
		queue_redraw()

func _draw() -> void:
	var traced := progress * EDGES.size()
	var stroke := clampf(size.x * 0.026, 1.2, 2.5)
	for i in EDGES.size():
		var start: Vector2 = POINTS[EDGES[i].x] * size
		var end: Vector2 = POINTS[EDGES[i].y] * size
		draw_line(start, end, Color("#464033"), stroke, true)
		var part := clampf(traced - i, 0.0, 1.0)
		if part > 0.0:
			draw_line(start, start.lerp(end, part), Color("#e4cfa0"), stroke, true)
	draw_circle(POINTS[0] * size, stroke, Color("#f0eee6"), true, -1, true)
