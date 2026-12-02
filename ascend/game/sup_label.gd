extends Label
# A Label that writes every exponent above the line: "3.1×10^78" sets 78 small and raised,
# "10^(…)" drops the parentheses and raises the whole group, and nested powers climb again.
# `text` stays the plain string (tests, accessibility); the stock glyphs are hidden.

const SHRINK := 0.62 # each exponent level is this much smaller
const RAISE := 0.42 # and its baseline this many of the parent's pixels higher
const EXPONENT_CHARS := "0123456789.−-"


func _ready() -> void:
	visible_characters = 0


# [[piece, level], …]: "^(" opens a raised group closed by its ")"; "^" before a number raises it.
static func runs(value: String) -> Array:
	var out: Array = []
	_parse(value, 0, 0, false, out)
	return out


static func _parse(s: String, i: int, level: int, group: bool, out: Array) -> int:
	while i < s.length():
		var c := s[i]
		if group and c == ")":
			return i + 1
		if c == "^" and i + 1 < s.length():
			i = _exponent(s, i + 1, level + 1, out)
			continue
		_emit(out, c, level)
		i += 1
	return i


static func _exponent(s: String, i: int, level: int, out: Array) -> int:
	if s[i] == "(":
		return _parse(s, i + 1, level, true, out)
	while i < s.length() and EXPONENT_CHARS.contains(s[i]):
		_emit(out, s[i], level)
		i += 1
	if i + 1 < s.length() and s[i] == "^":
		return _exponent(s, i + 1, level + 1, out)
	return i


static func _emit(out: Array, c: String, level: int) -> void:
	if not out.is_empty() and out[-1][1] == level:
		out[-1][0] += c
	else:
		out.append([c, level])


static func _pixels(base: int, level: int) -> int:
	return maxi(6, roundi(base * pow(SHRINK, level)))


# Ink box of the raised text: x is the width, y the height from the top of the highest
# exponent to the bottom of the line.
static func measure(font: Font, value: String, base: int) -> Vector2:
	var width := 0.0
	var top := font.get_ascent(base)
	for run: Array in runs(value):
		var px := _pixels(base, run[1])
		width += font.get_string_size(run[0], HORIZONTAL_ALIGNMENT_LEFT, -1.0, px).x
		top = maxf(top, _lift(base, run[1]) + font.get_ascent(px))
	return Vector2(width, top + font.get_descent(base))


static func _lift(base: int, level: int) -> float:
	var lift := 0.0
	for l in level:
		lift += _pixels(base, l) * RAISE
	return lift


func _draw() -> void:
	var font := get_theme_font("font")
	var base := get_theme_font_size("font_size")
	var box := measure(font, text, base)
	var x := 0.0
	match horizontal_alignment:
		HORIZONTAL_ALIGNMENT_CENTER:
			x = (size.x - box.x) * 0.5
		HORIZONTAL_ALIGNMENT_RIGHT:
			x = size.x - box.x
	var baseline := (size.y - box.y) * 0.5 + box.y - font.get_descent(base)
	if vertical_alignment == VERTICAL_ALIGNMENT_TOP:
		baseline = box.y - font.get_descent(base)
	var ink := get_theme_color("font_color")
	var outline := get_theme_constant("outline_size")
	var outline_ink := get_theme_color("font_outline_color")
	for run: Array in runs(text):
		var px := _pixels(base, run[1])
		var at := Vector2(x, baseline - _lift(base, run[1]))
		if outline > 0:
			draw_string_outline(font, at, run[0], HORIZONTAL_ALIGNMENT_LEFT, -1.0, px, outline, outline_ink)
		draw_string(font, at, run[0], HORIZONTAL_ALIGNMENT_LEFT, -1.0, px, ink)
		x += font.get_string_size(run[0], HORIZONTAL_ALIGNMENT_LEFT, -1.0, px).x
