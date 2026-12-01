extends RefCounted

const I18n = preload("res://i18n.gd")

const Growth = preload("res://growth.gd")
const Polygon = preload("res://polygon.gd")
const Scale = preload("res://scale.gd")
const Magnitudes = preload("res://magnitudes.gd")
# The Fibonacci series starts at F(2): F(102) < 2^70 < F(103).
const FIB_SHORTCUT_STEP := 101
const POLYGON_FEE := 1.55
const CREDIT_STEPS := [2, 6, 14]
const EXACT_FLOAT_LIMIT := 9007199254740992.0
const SCIENTIFIC_LIMIT := 1000000.0
const CIRCLE_EXACT_LIMIT := 32768

var stage := 0
var step := 0
var won := false
var previous_record := ""
var previous_title := ""
var _discount := 0
var _previous_fee := ""
var _carry: Dictionary = Scale.num(1.0) # unspent balance carried into this series
var _fee: Dictionary = {} # price of the previous gate, earned by every tap from Graham on
var _settled_detail: Array[Array] = [] # [stage, price, kept], formatted in the current language

func target() -> int:
	return Growth.safe_target(stage, _discount)

func ready() -> bool:
	return not won and (step >= target() or _covered())

# A balance carried in from earlier stages can pay the gate before this stage reaches it.
func _covered() -> bool:
	if stage == 0:
		return false
	var price := _total(_gain(stage, target(), _current_parameter()), target(), false)
	return not price.bound and Scale.cmp(_total(_gain(stage, step, _current_parameter()), step, true), price) >= 0

func skip_price() -> String:
	if Growth.key(stage) == "fib" and stage + 2 < Growth.count() and Growth.key(stage + 1) == "double" and Growth.budget(stage + 1) == 70:
		return Growth.value(stage + 1, Growth.budget(stage + 1))
	return ""

func can_skip() -> bool:
	return ready() and step >= FIB_SHORTCUT_STEP and not skip_price().is_empty()

func credit() -> int:
	if not ready() or stage + 1 >= Growth.count() or can_skip():
		return 0
	var earned := 0
	for threshold: int in CREDIT_STEPS:
		if step - target() >= threshold:
			earned += 1
	return Growth.budget(stage + 1) - Growth.safe_target(stage + 1, earned)

func next_target() -> int:
	var next_stage := stage + (2 if can_skip() else 1)
	if next_stage >= Growth.count():
		return 0
	return Growth.safe_target(next_stage, credit())

func next_price() -> String:
	var next_stage := stage + (2 if can_skip() else 1)
	if next_stage >= Growth.count():
		return ""
	if Growth.key(next_stage) == "sscg" and Growth.key(stage) == "tree":
		return _graph_value(next_target())
	return Growth.value(next_stage, next_target())

func _graph_value(index: int, parameter: String = "P") -> String:
	if index == 0:
		return "SSCG(%s)" % parameter
	return "SSCG(%s + %d)" % [parameter, index]

func _inherited_graph() -> bool:
	return Growth.key(stage) == "sscg" and not previous_record.is_empty()

func display_value(index: int) -> String:
	if _inherited_graph():
		return _graph_value(index)
	return Growth.value(stage, index)

func display_rule() -> String:
	if _inherited_graph():
		return I18n.t("P 是上系紀錄。每一下，圖的頂點額度再加 1。")
	return Growth.rule(stage, step)

func balance_text() -> String:
	return _visible_balance(52)

func compact_balance(width: int = 25) -> String:
	return _visible_balance(width)

func cost_text() -> String:
	return _visible_cost(48)

func compact_cost(width: int = 25) -> String:
	return _visible_cost(width)

func _visible_balance(width: int) -> String:
	if stage == 0:
		return ("%.10f" % (1.0 + _numeric_gain(stage, step, ""))).rstrip("0").trim_suffix(".")
	return _show(_total(_gain(stage, step, _current_parameter()), step, true), width)

func _visible_cost(width: int) -> String:
	if stage == 0:
		return str(POLYGON_FEE)
	return _show(_total(_gain(stage, target(), _current_parameter()), target(), false), width)

func last_increment_text(width: int = 25) -> String:
	if step <= 0:
		return "0"
	if stage == 0:
		if step > 1000000000:
			# Polygon.delta keeps this exponent exact as 1.9379 × 4^−step; write it in base ten.
			return Scale.sci(log(1.9379) / log(10.0) - float(step) * log(4.0) / log(10.0), 4, false)
		return Polygon.delta(step).replace(" ", "").replace("e−", "×10^−").trim_prefix("≈")
	return _show(_total(_increment(stage, step, _current_parameter()), 1, false), width)

func _show(amount: Dictionary, width: int) -> String:
	return Scale.text(amount, width)

# gain + taps × (previous gate price), optionally on top of the carried balance.
func _total(gain: Dictionary, taps: int, with_carry: bool) -> Dictionary:
	var total := gain
	if not _fee.is_empty():
		total = Scale.add(total, Scale.scale(_fee, float(taps)))
	return Scale.add(_carry, total) if with_carry else total

func _gain(position: int, reached: int, parameter: String) -> Dictionary:
	if reached == 0:
		return Scale.zero()
	var numeric := _numeric_gain(position, reached, parameter)
	return Scale.num(numeric) if is_finite(numeric) else _native_difference(position, reached, 0, parameter)

func _increment(position: int, reached: int, parameter: String) -> Dictionary:
	var numeric := _numeric_increment(position, reached, parameter)
	return Scale.num(numeric) if is_finite(numeric) else _native_difference(position, reached, reached - 1, parameter)

# Term(reached) − Term(from): the stage's native magnitude, or the best bound known.
func _native_difference(position: int, reached: int, from: int, parameter: String) -> Dictionary:
	var known := _symbolic_bound(position, reached, from)
	var best: Dictionary = Scale.with_bound(Scale.zero()) if known.is_empty() else known
	if not parameter.is_empty() and not Magnitudes.is_late(position):
		return best
	var now := Magnitudes.of(position, reached)
	if now.is_empty():
		return best
	if now.kind == Scale.LATE:
		# gain from 0 is the term itself; an increment is at least half of it (terms at least double)
		return now if from == 0 else Scale.scale(now, 0.5)
	var floor_ := _doubling_floor(position, reached, from, now)
	if not floor_.is_empty():
		best = Scale.larger(best, floor_)
	# An unknown or bounded earlier term cannot be subtracted from `now`.
	var before := Magnitudes.of(position, from) if from > 0 or Growth.key(position) != "busy_beaver" else Scale.zero()
	if before.is_empty() or before.bound:
		return best
	var difference := Scale.sub(now, before)
	if reached > from and Scale.is_zero(difference):
		difference = Scale.with_bound(difference) # an estimate can't certify 0
	# An unflagged estimate of the difference beats an equally large floor.
	return difference if Scale.cmp(difference, best) >= 0 else best


# Term(reached) − Term(from) ≥ Term(reached)/d when every term is at least d/(d−1) times the one
# before (d = 2 for these stages; 3 for Fibonacci, F(n+2) ≤ 3·F(n)). Needs a certified `now`
# (a lower bound): halving a rounded estimate would certify nothing. Graham and Conway terms
# far more than double (G(n+1) = 3↑^G(n) 3; a chain's last entry expands to the previous
# chain), and `now` only bounds them from below.
func _doubling_floor(position: int, reached: int, from: int, now: Dictionary) -> Dictionary:
	if reached <= from or not now.bound:
		return {}
	var divisor := 0.0
	match Growth.key(position):
		"fib":
			divisor = 3.0
		"double", "pi_digits", "factorial", "graphs", "square", "growing_power", "tower", "tower_double", \
		"tower_in_tower", "triple", "quadruple", "quintuple", "sextuple", "variable_arrows", "graham", "conway":
			divisor = 2.0
	# The 1e-9 margin covers float error in the scaled logarithm.
	return {} if divisor == 0.0 else Scale.with_bound(Scale.scale(now, 1.0 / (divisor * (1.0 + 1e-9))))

# Weak but proven bounds where no closed form is used.
func _symbolic_bound(position: int, reached: int, from: int) -> Dictionary:
	if reached <= from:
		return {}
	var minimum := -1.0
	match Growth.key(position):
		"square_partitions":
			if from == 0 and reached > 279:
				minimum = float(Growth._partitions(400, true) - Growth._partitions(121, true))
			else:
				# Partitions without a 1 are new. Every nonnegative solution
				# 4x + 9y = 121 + reached is one, with one y in each group of four.
				@warning_ignore("integer_division")
				minimum = float(reached / 36 + (reached % 36 + 121) / 36)
		"partitions", "plane_partitions":
			minimum = float(reached - from)
		"primes":
			minimum = float(reached - from)
		"lattice_circle":
			minimum = float(reached - from) * 4.0
	return {} if minimum < 0.0 else Scale.num(minimum, true)

func _numeric_increment(position: int, reached: int, parameter: String) -> float:
	var key := Growth.key(position)
	var n := float(reached)
	match key:
		"harmonic":
			return 1.0 / n
		"inverse_sqrt":
			return 1.0 / sqrt(n)
		"wave":
			return float(Growth.WAVE[(reached - 1) % Growth.WAVE.size()])
		"log_add":
			return float(Growth._bit_length(reached))
		"triangular":
			var candidate := int((sqrt(8.0 * n + 1.0) - 1.0) / 2.0)
			# At large indices the float estimate can straddle an integer boundary.
			for index in range(maxi(1, candidate - 1), candidate + 2):
				var left := (index >> 1) if index % 2 == 0 else index
				var right := index + 1 if index % 2 == 0 else ((index + 1) >> 1)
				@warning_ignore("integer_division")
				if reached % left == 0 and reached / left == right:
					return n + 1.0
			return 1.0
		"rule90":
			var rows := reached
			var lights := 1.0
			while rows > 0:
				rows &= rows - 1
				lights *= 2.0
			return lights
		"primes":
			if reached < 4096:
				return n + 1.0 if Growth._is_prime(reached) else 1.0
		"golomb":
			var next := mini(reached, 0x7ffffffffffffffe) + 1
			return float(Growth.golomb(next) - Growth.golomb(reached))
		"lattice_circle":
			if reached <= CIRCLE_EXACT_LIMIT:
				return float(Growth._circle_points(reached + 1) - Growth._circle_points(reached))
			return NAN
		"sandpile":
			var radius := float(reached >> 1)
			return 1.0 + radius * radius if reached % 2 == 0 else 1.0
		"fib":
			# F(n+2) − F(n+1) = F(n).
			if reached <= 92:
				return _integer_amount(Growth.value(position, reached - 2)) if reached > 1 else 1.0
			if reached < 1430:
				return pow((1.0 + sqrt(5.0)) * 0.5, n) / sqrt(5.0)
		"double":
			if reached < 990:
				return pow(2.0, n - 1.0)
	var current := _numeric_gain(position, reached, parameter)
	var previous := _numeric_gain(position, reached - 1, parameter)
	return current - previous

func _increment_expression(position: int, reached: int, parameter: String) -> String:
	match Growth.key(position):
		"fib":
			return "F(%d)" % reached
		"double":
			return "2^%d" % (reached - 1)
		"factorial":
			return "%d×%d!" % [reached + 1, reached + 1]
		"primes":
			return I18n.t("1 + %d×[%d 為質數]") % [reached, reached]
		"sscg":
			if not parameter.is_empty():
				parameter = "P"
	var current := _exact_value(position, reached, parameter)
	var previous := _exact_value(position, reached - 1, parameter)
	return current if previous == "0" else "(%s − %s)" % [current, previous]

func _sum_text(first: String, second: String) -> String:
	if second.is_empty() or second == "0":
		return first
	if first.is_empty() or first == "0":
		return second
	return "%s + %s" % [first, second]

func balance_detail() -> String:
	var parameter := _current_parameter()
	var lines := PackedStringArray([I18n.t("起始餘額 1 元")])
	for entry in _settled_detail:
		lines.append(I18n.t("%s：支付 %s，餘留 %s") % [Growth.title(entry[0]), entry[1], entry[2]])
	lines.append(I18n.t("再加本系新增量 %s") % _gain_expression(stage, step, parameter))
	if step > 0:
		lines.append(I18n.t("本下新增量 = %s") % _sum_text(_increment_expression(stage, step, parameter), _previous_fee))
	if stage + 1 < Growth.count():
		lines.append(I18n.t("躍遷價 = %s") % _price_expression(stage, target(), parameter))
	return "\n".join(lines)

func _current_parameter() -> String:
	return previous_record if _inherited_graph() else ""

func _numeric_gain(position: int, reached: int, parameter: String) -> float:
	if reached == 0:
		return 0.0
	if not parameter.is_empty():
		return NAN
	var key := Growth.key(position)
	var n := float(reached)
	match key:
		"pi":
			# The arcs are already indistinguishable from π/2 at float precision here.
			if reached > 26:
				return PI / 2.0 - 1.0
			var sides := float(1 << (reached + 1))
			return sides * sin(PI / sides) / 2.0 - 1.0
		"harmonic", "inverse_sqrt":
			if reached > Growth.EXACT_ARITHMETIC_STEPS:
				# Euler–Maclaurin tails for H_n and the generalized H_(n, 1/2).
				if key == "harmonic":
					return log(n) + 0.5772156649015329 + 0.5 / n - 1.0 / (12.0 * n * n)
				return 2.0 * sqrt(n) - 1.4603545088095868 + 0.5 / sqrt(n) - 1.0 / (24.0 * n * sqrt(n))
			var total := 0.0
			for i in range(1, reached + 1):
				total += 1.0 / (sqrt(float(i)) if key == "inverse_sqrt" else float(i))
			return total
		"wave":
			var total := (n - float(reached % 8)) * 3.0
			for i in range(reached % 8):
				total += float(Growth.WAVE[i])
			return total
		"log_add":
			var bits := Growth._bit_length(reached)
			return (n + 1.0) * bits - pow(2.0, bits) + 1.0
		"triangular":
			var bursts := floorf((sqrt(8.0 * n + 1.0) - 1.0) / 2.0)
			return n + bursts * (bursts + 1.0) * (bursts + 2.0) / 6.0
		"sandpile":
			var radius := float(reached >> 1)
			return n + radius * (radius + 1.0) * (radius * 2.0 + 1.0) / 6.0
		"rule90":
			if reached > 1000000:
				return _rule90_gain(reached)
		"lattice_circle":
			if reached <= CIRCLE_EXACT_LIMIT:
				return float(Growth._circle_points(reached + 1) - Growth._circle_points(1))
			return PI * (n + 1.0) * (n + 1.0) - Growth._circle_points(1)
		"fib":
			if reached > 90 and reached < 1430:
				return pow((1.0 + sqrt(5.0)) * 0.5, n + 2.0) / sqrt(5.0) - 1.0
		"double":
			if reached >= 63 and reached < 990:
				return pow(2.0, n) - 1.0
		"pi_digits":
			if reached >= 15 and reached < 295:
				return PI * pow(10.0, n) - 3.0
		"factorial":
			if reached > 18 and reached < 160:
				var product := 1.0
				for i in range(2, reached + 3):
					product *= float(i)
				return product - 2.0
		"graphs":
			if reached > 9 and reached <= 42:
				return pow(2.0, (n + 2.0) * (n + 1.0) * 0.5) - 2.0
		"square":
			if reached >= 6 and reached <= 9:
				return pow(2.0, pow(2.0, n)) - 2.0
		"growing_power":
			if reached == 4 or reached == 5:
				return pow(2.0, Growth._factorial(reached + 1)) - 2.0
	var before := _integer_amount(Growth.value(position, 0))
	var after := _integer_amount(Growth.value(position, reached))
	return after - before

func _rule90_gain(reached: int) -> float:
	# Avoid adding one to the signed step counter. Read the prefix by set bits,
	# then account for the final row itself.
	var total := 0.0
	var scale := 1.0
	for bit in range(Growth._bit_length(reached) - 1, -1, -1):
		if reached & (1 << bit):
			total += scale * pow(3.0, bit)
			scale *= 2.0
	return total + scale - 1.0

func _integer_amount(raw: String) -> float:
	var digits := raw.replace(",", "")
	if digits.length() > 19 or not digits.is_valid_int():
		return NAN
	var amount := float(digits)
	return amount if amount >= 0.0 else NAN

func _native_gain(position: int, reached: int, parameter: String) -> String:
	if reached == 0:
		return "0"
	var before := _exact_value(position, 0, parameter)
	var after := _exact_value(position, reached, parameter)
	return after if before == "0" else "(%s − %s)" % [after, before]

func _gain_expression(position: int, reached: int, parameter: String) -> String:
	return _sum_text("0" if reached == 0 else _native_gain(position, reached, parameter), _scaled_fee(reached, _previous_fee))

func _scaled_fee(clicks: int, fee: String) -> String:
	if clicks <= 0 or fee.is_empty():
		return ""
	if clicks == 1:
		return fee
	var grouped := fee if fee.begins_with("(") and fee.ends_with(")") and not fee.contains(" + ") else "(%s)" % fee
	return "%d×%s" % [clicks, grouped]

func _price_expression(position: int, required: int, parameter: String) -> String:
	return str(POLYGON_FEE) if position == 0 else _gain_expression(position, required, parameter)

func _exact_value(position: int, reached: int, parameter: String) -> String:
	match Growth.key(position):
		"pi":
			return "1" if reached == 0 else "2^%d × sin(π / 2^%d)" % [reached, reached + 1]
		"harmonic":
			return "0" if reached == 0 else "Σ₁…%d 1/k" % reached
		"inverse_sqrt":
			return "0" if reached == 0 else "Σ₁…%d 1/√k" % reached
		"pi_digits":
			return "3" if reached == 0 else "⌊π·10^%d⌋" % reached
		"sscg":
			if not parameter.is_empty():
				return _graph_value(reached, parameter)
		"conway":
			return "27" if reached == 0 else "(%s)" % Growth.value(position, reached)
		"beeping_beaver":
			if reached == 4:
				return "BBB(5)"
	return Growth.value(position, reached)

func _settle_leap(position: int, reached: int, required: int, parameter: String) -> void:
	var price := _price_expression(position, required, parameter)
	var price_scale := _total(_gain(position, required, parameter), required, false)
	var contribution := "0"
	if position == 0:
		# the fee swallows the gate's gain; only taps beyond the gate carry on
		_carry = Scale.num(_numeric_gain(position, reached, parameter) - _numeric_gain(position, required, parameter))
		contribution = "%s − %s" % [_exact_value(position, reached, parameter), POLYGON_FEE]
	elif reached < required:
		# Paid early from the carried balance: what is left is balance − price.
		_carry = Scale.sub(_total(_gain(position, reached, parameter), reached, true), price_scale)
		contribution = "(%s − %s)" % [_exact_value(position, reached, parameter), _exact_value(position, required, parameter)]
		var unpaid := _scaled_fee(required - reached, _previous_fee)
		if not unpaid.is_empty():
			contribution = "%s − %s" % [contribution, unpaid]
	elif reached != required:
		var after := _exact_value(position, reached, parameter)
		var gate_value := _exact_value(position, required, parameter)
		var fee := _scaled_fee(reached - required, _previous_fee)
		contribution = _sum_text("(%s − %s)" % [after, gate_value], fee)
		var earned := _numeric_gain(position, reached, parameter)
		var at_gate := _numeric_gain(position, required, parameter)
		var surplus := Scale.num(earned - at_gate) if is_finite(earned) and is_finite(at_gate) else _native_difference(position, reached, required, parameter)
		if not _fee.is_empty():
			surplus = Scale.add(surplus, Scale.scale(_fee, float(reached - required)))
		_carry = Scale.add(_carry, surplus)

	_settled_detail.append([position, price, contribution])
	# From Conway on, each click also earns the actual preceding gate price.
	if Growth.key(position) == "graham" or not _fee.is_empty():
		_fee = price_scale
		_previous_fee = price


func comparison() -> String:
	if previous_record.is_empty() or stage == 0:
		return ""
	var former := Growth.key(stage - 1)
	if former == "wave" and Growth.key(stage) == "log_add":
		var current := display_value(step).replace(",", "")
		if current.is_valid_int() and current.length() < 17:
			var goal := int(current)
			if goal <= 0:
				return I18n.t("用上一系需點 %d 下") % 0
			@warning_ignore("integer_division")
			var cycles := (goal - 1) / 24
			var needed := cycles * 8
			var total := cycles * 24
			for delta: int in [4, 5, 4, 3, 2, 1, 2, 3]:
				total += delta
				needed += 1
				if total >= goal:
					break
			return I18n.t("用上一系需點 %d 下") % needed
	if former == "fib" and Growth.key(stage) == "double" and step <= 60:
		var goal := 1 << step
		var a := 1
		var b := 2
		var needed := 0
		while a < goal:
			var next := a + b
			a = b
			b = next
			needed += 1
		return I18n.t("用費波那契需點 %d 下") % needed
	if former == "fib" and Growth.key(stage) == "double":
		var estimate := ceili((step * log(2.0) + log(sqrt(5.0))) / log((1.0 + sqrt(5.0)) / 2.0)) - 2
		return I18n.t("用費波那契約需點 %d 下") % estimate
	return ""

func grow() -> void:
	if not won:
		step += 1

func advance() -> void:
	if not ready():
		return
	if stage == Growth.count() - 1:
		won = true
		return
	var skipped := can_skip()
	var next_stage := stage + (2 if skipped else 1)
	var next_discount := credit()
	_settle_leap(stage, step, target(), _current_parameter())
	var record := display_value(step)
	if _inherited_graph():
		record = _graph_value(step, previous_record)
	previous_record = record
	previous_title = Growth.STAGES[stage][1] # translated where shown
	stage = next_stage
	step = 0
	_discount = next_discount

func jump_to_stage(index: int) -> bool:
	if index < 0 or index >= Growth.count():
		return false
	reset()
	# Rebuild prices and records by settling each prerequisite exactly at its gate.
	while stage < index:
		step = target()
		advance()
	return true

func reset() -> void:
	_previous_fee = ""
	_carry = Scale.num(1.0)
	_fee = {}
	stage = 0
	step = 0
	_discount = 0
	won = false
	previous_record = ""
	previous_title = ""
	_settled_detail.clear()
