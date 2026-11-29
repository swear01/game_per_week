extends RefCounted
# Base-ten magnitude of each stage's native term (see scale.gd). Empty when nothing
# useful is known. Exact small terms come from Growth; larger ones from logarithms.

const Growth = preload("res://growth.gd")
const Scale = preload("res://scale.gd")
const LOG10_PHI := 0.20898764024997873
# One notation past scientific notation: f[α](n), the fast-growing hierarchy f_α at the step n.
# Each stage from "square" on gets its own level α (a growth-class label, not a computed value;
# the argument is the step). Levels rise with the stage, so the stage's gate price rises too.
# Sources: Wainer/Löb-Wainer fast-growing hierarchy (Wikipedia "Fast-growing hierarchy");
# Googology Wiki on f_ω+1 ≈ Graham, f_ε₀ ≈ Goodstein, TREE far above f_Γ₀ (its exact level is
# disputed); busy beaver outgrows every computable f_α, so BB, its oracle versions and Rayo
# take the symbols ω₁, ω₂, ω₃ and Ω.
const LATE_RUNGS := ["square", "growing_power", "tower", "tower_double", "tower_in_tower", "triple",
		"quadruple", "quintuple", "sextuple", "variable_arrows", "graham", "conway", "bowers",
		"fast_goodstein", "tree", "sscg", "busy_beaver", "beeping_beaver", "oracle_beaver", "rayo"]
const LEVELS := ["2", "3", "4", "5", "6", "7", "8", "9", "10", "ω", "ω+1", "ω²", "ω^ω", "ε₀", "Γ₀",
		"SVO", "ω₁", "ω₂", "ω₃", "Ω"]


static func label(rung: int, n: int) -> String:
	return "f[%s](%d)" % [LEVELS[rung], n]


static func is_late(stage: int) -> bool:
	return Growth.key(stage) in LATE_RUNGS


# Scientific notation while it lasts (10^t with t below 10^6); then f[α](n).
static func of(stage: int, n: int) -> Dictionary:
	n = mini(n, Growth.INT_MAX - 3) # n + 2 must not wrap; a slightly smaller n only understates
	var rung := LATE_RUNGS.find(Growth.key(stage))
	var m := _native(stage, n)
	if rung < 0 or (not m.is_empty() and (m.kind == Scale.NUM or (m.kind == Scale.TOWER and m.h.kind == Scale.NUM and m.h.x == 1.0))):
		return m
	return Scale.late(rung, n, label(rung, n), 1.0, label(rung, maxi(n - 1, 0)))


static func _native(stage: int, n: int) -> Dictionary:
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
