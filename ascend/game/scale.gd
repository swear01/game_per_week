extends RefCounted
# Base-ten magnitudes for the HUD. A magnitude is a Dictionary:
#   num    {x}       a plain float below 10^300
#   tower  {h, t}    10^10^…^10^t with h (a magnitude) tens, t in [6, 10^6)
#   arrow  {r, k}    ≥ 10 ↑^r k   (lower bound only)
#   late   {rung, n, k, label}  ≈ k × (the stage's own growth function at n), ranked by rung, n, k (lower bound only)
# cmp() ranks by kind and is only a heuristic for picking one floor; never a proof of order.
# Sums and differences of towers at height ≥ 2 return the larger term: the omitted
# change moves the displayed mantissa by less than 10^-6 relative.

const NUM := 0
const TOWER := 1
const ARROW := 2
const LATE := 3
const LOG10_2 := 0.30102999566398120
const FLOAT_LOG := 300.0
const TOP_LIMIT := 1000000.0
const DECIMALS := 5


static func num(x: float, bound: bool = false) -> Dictionary:
	if x >= pow(10.0, FLOAT_LOG):
		return tower(num(1.0), log(x) / log(10.0), bound)
	return {"kind": NUM, "x": maxf(x, 0.0), "bound": bound}


# 10^10^…^10^t with `h` tens; settles the normal form.
static func tower(h: Dictionary, t: float, bound: bool = false) -> Dictionary:
	if h.kind == NUM and h.x < 1.0:
		return num(t, bound)
	if is_nan(t):
		return num(0.0, true)
	if t > 1e300:
		t = 1e300 # inf would loop forever; a smaller t only understates
		bound = true
	while t >= TOP_LIMIT:
		t = log(t) / log(10.0)
		h = add(h, num(1.0))
	if h.kind == NUM and h.x == 1.0 and t < FLOAT_LOG:
		return num(pow(10.0, t), bound)
	return {"kind": TOWER, "h": h, "t": t, "bound": bound}


static func arrow(r: int, k: Dictionary) -> Dictionary:
	return {"kind": ARROW, "r": r, "k": k, "bound": true}


# `prev` is the label at n − 1, the floor of half a term.
static func late(rung: int, n: int, label: String, k: float = 1.0, prev: String = "") -> Dictionary:
	return {"kind": LATE, "rung": rung, "n": n, "k": k, "label": label, "prev": prev, "bound": true}


static func from_log(logarithm: float, bound: bool = false) -> Dictionary:
	return tower(num(1.0), logarithm, bound)


static func zero() -> Dictionary:
	return num(0.0)


static func with_bound(m: Dictionary) -> Dictionary:
	var copy := m.duplicate()
	copy.bound = true
	return copy


static func is_zero(m: Dictionary) -> bool:
	return m.kind == NUM and m.x <= 0.0


static func _log10(x: float) -> float:
	return log(x) / log(10.0)


static func cmp(a: Dictionary, b: Dictionary) -> int:
	if a.kind != b.kind:
		return -1 if a.kind < b.kind else 1
	match a.kind:
		NUM:
			return signi(int(sign(a.x - b.x)))
		TOWER:
			var by_height := cmp(a.h, b.h)
			return by_height if by_height != 0 else signi(int(sign(a.t - b.t)))
		ARROW:
			if a.r != b.r:
				return -1 if a.r < b.r else 1
			return cmp(a.k, b.k)
	if a.rung != b.rung:
		return -1 if a.rung < b.rung else 1
	if a.n != b.n:
		return -1 if a.n < b.n else 1
	return signi(int(sign(a.k - b.k)))


static func exp10(m: Dictionary) -> Dictionary:
	match m.kind:
		NUM:
			return from_log(m.x, m.bound)
		TOWER:
			return tower(add(m.h, num(1.0)), m.t, m.bound)
	return m


# 2^m
static func exp2(m: Dictionary) -> Dictionary:
	return exp10(scale(m, LOG10_2))


# m × c for any c > 0.
static func scale(m: Dictionary, c: float) -> Dictionary:
	if c <= 0.0:
		return zero()
	if m.kind == NUM:
		return num(m.x * c, m.bound)
	if m.kind == LATE:
		# k × f(n) × c; below 1 fall back to f(n−1) ≤ f(n)/2 (each term at least doubles)
		if m.k * c >= 1.0:
			return late(m.rung, m.n, m.label, m.k * c, m.prev)
		return late(m.rung, m.n - 1, m.prev) if m.n > 1 and not m.prev.is_empty() else num(0.0, true)
	if m.kind == ARROW:
		if c >= 1.0:
			return m # understates
		# c ≥ 0.1: X·c ≥ 10↑^(r−1) k for X = 10↑^r k (k ≥ 3, r ≥ 2)
		return arrow(m.r - 1, m.k) if m.r >= 2 and c >= 0.1 else zero()
	if m.kind != TOWER:
		return m
	if m.h.kind == NUM and m.h.x == 1.0:
		return tower(m.h, m.t + _log10(c), m.bound)
	if m.h.kind == NUM and m.h.x == 2.0 and m.t < FLOAT_LOG:
		return tower(m.h, m.t + _log10(1.0 + _log10(c) / pow(10.0, m.t)), m.bound)
	if c >= 1.0:
		return m # understates
	# height ≥ 3: the true change in t is far below 10^-9 relative, so this slack is a valid floor
	return tower(m.h, m.t * (1.0 - 1e-9), true)


static func add(a: Dictionary, b: Dictionary) -> Dictionary:
	if cmp(a, b) < 0:
		var swap := a
		a = b
		b = swap
	var bound: bool = a.bound or b.bound
	if is_zero(b):
		return a if bound == a.bound else with_bound(a)
	if a.kind == NUM:
		return num(a.x + b.x, bound)
	if a.kind == LATE and b.kind == LATE and a.rung == b.rung and a.n == b.n:
		return late(a.rung, a.n, a.label, a.k + b.k, a.prev)
	if a.kind == TOWER and a.h.kind == NUM and a.h.x == 1.0:
		return tower(a.h, a.t + _log10(1.0 + _ratio(a, b)), bound)
	return a if bound == a.bound else with_bound(a)


# b / a for a = 10^t, b ≤ a.
static func _ratio(a: Dictionary, b: Dictionary) -> float:
	if b.kind == NUM:
		return b.x * pow(10.0, -a.t)
	if b.kind == TOWER and b.h.kind == NUM and b.h.x == 1.0:
		return pow(10.0, b.t - a.t)
	return 0.0


# 1 − 10^-x for x > 0, never above the true value (alternating series, then 1e-9 slack).
static func _one_minus_exp(x: float) -> float:
	return (x * (1.0 - x / 2.0) if x < 0.00001 else 1.0 - exp(-x)) * (1.0 - 1e-9)


# Certified lower bound of A − B (≥ 0) from A ≥ a and B = b exactly. A bounded b has no
# known upper limit, so only 0 is certified. For two exact magnitudes whose logarithms differ
# by more than 20 the answer is `a` (relative error < 1e-20); a bounded `a` gets a/2 instead.
static func sub(a: Dictionary, b: Dictionary) -> Dictionary:
	if b.bound:
		return num(0.0, true)
	if cmp(a, b) <= 0:
		return num(0.0, a.bound)
	if a.kind == NUM:
		return num(a.x - b.x, a.bound)
	if a.kind == LATE:
		return a # an exact b is dwarfed by a late term
	var both_towers: bool = a.kind == TOWER and b.kind == TOWER and a.h.kind == NUM and b.h.kind == NUM
	if a.kind == TOWER and a.h.kind == NUM and a.h.x == 1.0:
		var frac: float = 1.0 - b.x * pow(10.0, -a.t) if b.kind == NUM else _one_minus_exp((a.t - b.t) * log(10.0))
		return tower(a.h, a.t + _log10(frac), a.bound) if frac > 0.0 else num(0.0, true)
	if both_towers and a.h.x == 2.0 and b.h.x == 2.0 and a.t < FLOAT_LOG:
		var gap := pow(10.0, a.t) - pow(10.0, b.t) # log10 a − log10 b
		if gap <= 20.0:
			var frac := _one_minus_exp(gap * log(10.0))
			return tower(a.h, a.t + _log10(1.0 + _log10(frac) / pow(10.0, a.t)), a.bound) if frac > 0.0 else num(0.0, true)
	var far: bool = b.kind == NUM or (a.kind == TOWER and b.kind == TOWER and _gap(a.h, b.h)) \
			or (both_towers and a.h.x == b.h.x and a.t - b.t > 0.001) \
			or (both_towers and b.h.x >= 1.0 and a.h.x == b.h.x + 1.0 and a.t >= 6.0 \
			and pow(10.0, minf(a.t, 8.0)) - b.t > 20.0) # one layer up: 10^a.t against b.t
	if not far:
		return num(0.0, true)
	return scale(a, 0.5) if a.bound else a


# Certified x ≥ y + 2 for tower heights; then 10↑↑x ≥ 2 · 10↑↑y.
static func _gap(x: Dictionary, y: Dictionary) -> bool:
	if x.kind == NUM:
		return y.kind == NUM and y.x + 2.0 <= x.x
	if x.kind != TOWER:
		return false
	return y.kind == NUM or (y.kind == TOWER and _gap(x.h, y.h))


static func larger(a: Dictionary, b: Dictionary) -> Dictionary:
	return a if cmp(a, b) >= 0 else b


# Lower bound of 2 ↑↑ h. Lemma: 2↑↑h ≥ 10↑↑(h−3) for h ≥ 4, so tower(hs, 6) ≤ 10↑↑(hs+1) is a
# floor whenever hs ≤ h − 4 (h/2 when h is too big for floats to subtract 4).
static func tower2(h: Dictionary) -> Dictionary:
	if h.kind != NUM:
		return tower(scale(h, 0.5), 6.0, true)
	var value := num(1.0)
	for i in int(minf(h.x, 20.0)):
		value = exp2(value)
	if h.x <= 20.0:
		return value
	return larger(value, tower(num(h.x - 4.0 if h.x < 1e12 else h.x * 0.5), 6.0, true))


# Lower bound of 2 ↑^r k. Lemmas (induction on k): 2↑↑k ≥ 10↑↑(k−3), and
# 2↑^r k ≥ 10↑^r (k−2) for r ≥ 3 and k ≥ 3.
static func up2(r: int, k: int) -> Dictionary:
	if k <= 0:
		return num(1.0)
	if k <= 2:
		return num(2.0 if k == 1 else 4.0)
	if r == 1:
		return exp2(num(float(k)))
	if r == 2:
		return tower2(num(float(k)))
	if k >= (6 if r == 3 else 5):
		return arrow(r, num(float(k - 2)))
	return up2_of(r - 1, up2(r, k - 1))


# 2 ↑^r k for a magnitude k. For r ≥ 3 and k ≥ 4: 2↑^r k ≥ 10↑^(r−1) k, because
# 2↑^r k ≥ 10↑^(r−1)(10↑^r(k−3)) and 10↑^r(k−3) ≥ k.
static func up2_of(r: int, k: Dictionary) -> Dictionary:
	if k.kind == NUM and k.x < 1000000.0:
		return up2(r, int(k.x))
	if r == 1:
		return exp2(k)
	if r == 2:
		return tower2(k)
	return arrow(r - 1, k)


# ---------------------------------------------------------------- text

static func is_lower_bound(m: Dictionary) -> bool:
	if m.bound or m.kind >= ARROW:
		return true
	return m.kind == TOWER and not (m.h.kind == NUM and m.h.x <= 4.0)


# Text without the leading ≥, at most `width` characters where possible. When the exact
# shape does not fit it falls back to a provably smaller floor (see _floors).
static func text(m: Dictionary, width: int = 52) -> String:
	return _fit(m, width)[0]


# text() with the single leading ≥ whenever it is a lower bound or was shortened to a floor.
static func display(m: Dictionary, width: int = 52) -> String:
	var fit := _fit(m, width)
	return ("≥" if is_lower_bound(m) or fit[1] else "") + fit[0]


static func _fit(m: Dictionary, width: int) -> Array:
	var candidates: Array = [m] + _floors(m)
	var result := ""
	for index in candidates.size():
		var down: bool = index > 0 or is_lower_bound(m)
		for decimals in range(DECIMALS, -1, -1):
			result = _text(candidates[index], decimals, down, width)
			if result.length() <= width:
				return [result, index > 0]
	return [result, true]


# Magnitudes each provably ≤ m, longest text first. Every non-NUM magnitude is ≥ 10^300;
# tower(h,t) ≥ 10↑↑h; arrow(r,k≥3) ≥ arrow(2,k); G(d) ≥ 10↑↑↑B ≥ 10↑↑10^12.
static func _floors(m: Dictionary) -> Array:
	var tiny := num(pow(10.0, FLOAT_LOG), true)
	match m.kind:
		TOWER:
			return [arrow(2, m.h), tiny]
		ARROW:
			return [arrow(2, m.k), tiny] if m.r > 2 else [tiny]
		LATE:
			return [late(m.rung, m.n, m.label, 1.0, m.prev), tiny]
	return []


static func _text(m: Dictionary, decimals: int, down: bool, width: int) -> String:
	match m.kind:
		NUM:
			return _plain(m.x, decimals, down)
		TOWER:
			if m.h.kind == NUM and m.h.x <= 4.0:
				var top := sci(m.t, decimals, down)
				return top if m.h.x == 1.0 else "10^".repeat(int(m.h.x) - 1) + "(" + top + ")"
			return "10↑↑" + _wrap(_text(m.h, decimals, true, width))
		ARROW:
			var arrows := "↑".repeat(m.r) if m.r <= 6 else "↑{%d}" % m.r
			return "10%s%s" % [arrows, _wrap(_text(m.k, decimals, true, width))]
		LATE:
			if m.k < 2.0:
				return m.label
			return "%s×%s" % [_wrap(_plain(floorf(m.k), decimals, true)), m.label]
	return ""


static func _wrap(inner: String) -> String:
	return inner if inner.is_valid_int() else "(" + inner + ")"


static func _plain(x: float, decimals: int, down: bool) -> String:
	if x >= TOP_LIMIT or (x > 0.0 and x < 0.0001):
		return sci(_log10(x), decimals, down, x)
	if x == floorf(x):
		return str(int(x))
	return String.num(x, 4)


# m×10^e for 10^logarithm. The mantissa comes from `value` when it is known exactly.
static func sci(logarithm: float, decimals: int, down: bool, value: float = 0.0) -> String:
	var exponent := floori(logarithm)
	if value > 0.0 and pow(10.0, exponent + 1) <= value:
		exponent += 1 # log10 rounded down across an exact power of ten
	var mantissa := value / pow(10.0, exponent) if value > 0.0 else pow(10.0, logarithm - exponent)
	var places := pow(10.0, decimals)
	var digits := floorf(mantissa * places) if down else roundf(mantissa * places)
	if digits >= 10.0 * places:
		if down:
			digits = 10.0 * places - 1.0 # never promote a floor
		else:
			digits = places
			exponent += 1
	var shown := String.num(digits / places, decimals).trim_suffix(".0")
	if shown == "1":
		return "10^" + str(exponent).replace("-", "−")
	return shown + "×10^" + str(exponent).replace("-", "−")
