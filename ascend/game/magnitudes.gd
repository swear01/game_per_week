extends RefCounted
# Base-ten magnitude of each stage's native term (see scale.gd). Empty when nothing
# useful is known. Exact small terms come from Growth; larger ones from logarithms.

const Growth = preload("res://growth.gd")
const Scale = preload("res://scale.gd")
const LOG10_PHI := 0.20898764024997873
# From Graham on each stage is its own growth function, placed at a rung of the fast-growing
# hierarchy (G ≈ f_ω+1, FastG ≈ f_ε₀, TREE and SSCG far above, then the uncomputable beavers and
# Rayo). Rungs rank them; the stage's own notation and a small argument name the value.
const LATE_RUNGS := ["graham", "conway", "bowers", "fast_goodstein", "tree", "sscg", "busy_beaver",
		"beeping_beaver", "oracle_beaver", "rayo"]


static func is_late(stage: int) -> bool:
	return Growth.key(stage) in LATE_RUNGS


static func of(stage: int, n: int) -> Dictionary:
	n = mini(n, Growth.INT_MAX - 3) # n + 2 must not wrap; a slightly smaller n only understates
	var exact := _exact(Growth.value(stage, n))
	if exact >= 0.0:
		return Scale.num(exact)
	var m := float(n)
	match Growth.key(stage):
		"fib":
			return Scale.from_log((m + 2.0) * LOG10_PHI - 0.5 * _log10(5.0))
		"double":
			return Scale.from_log(m * Scale.LOG10_2)
		"pi_digits":
			return Scale.from_log(m + _log10(PI))
		"factorial":
			return Scale.from_log(_log10_factorial(m + 2.0))
		"graphs":
			return Scale.from_log((m + 2.0) * (m + 1.0) * 0.5 * Scale.LOG10_2)
		"square":
			return _two_to_the(m * Scale.LOG10_2)
		"growing_power":
			return _two_to_the(_log10_factorial(m + 1.0))
		"tower":
			return Scale.tower2(Scale.num(m + 1.0))
		"tower_double":
			return Scale.tower2(Scale.from_log(m * Scale.LOG10_2))
		"tower_in_tower":
			return Scale.tower2(Scale.tower2(Scale.num(m + 1.0)))
		"triple":
			return Scale.up2(3, n + 1)
		"quadruple", "quintuple", "sextuple":
			return Scale.up2(3 + ["quadruple", "quintuple", "sextuple"].find(Growth.key(stage)) + 1, n + 2)
		"variable_arrows":
			# 3↑↑↑3 = 3 ↑↑ 7625597484987 ≥ 2 ↑↑ …; and 3↑^r 3 ≥ 10↑^(r−1) 10 beyond.
			if n == 2:
				return Scale.with_bound(Scale.tower2(Scale.num(7625597484987.0)))
			return Scale.arrow(n, Scale.num(10.0))
		"graham", "conway", "bowers", "fast_goodstein", "tree", "sscg", "busy_beaver", "beeping_beaver", \
		"oracle_beaver", "rayo":
			return Scale.late(LATE_RUNGS.find(Growth.key(stage)), n, Growth.value(stage, n), 1.0, Growth.value(stage, maxi(n - 1, 0)))
	return {}


# 2^(2^n) shapes: the exponent L has log10 L = exponent_log10 + log10(log10 2).
static func _two_to_the(exponent_log10: float) -> Dictionary:
	return Scale.exp10(Scale.exp10(Scale.num(exponent_log10 + _log10(Scale.LOG10_2))))


static func _exact(raw: String) -> float:
	var digits := raw.replace(",", "")
	return float(digits) if digits.length() <= 19 and digits.is_valid_int() else -1.0


static func _log10(x: float) -> float:
	return log(x) / log(10.0)


# Stirling with the first correction; exact below 20.
static func _log10_factorial(k: float) -> float:
	if k < 20.0:
		var product := 1.0
		for i in range(2, int(k) + 1):
			product *= float(i)
		return _log10(product)
	return ((k + 0.5) * log(k) - k + 0.5 * log(TAU) + 1.0 / (12.0 * k)) / log(10.0)
