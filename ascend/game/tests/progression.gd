extends SceneTree

const Run = preload("res://run.gd")
const Growth = preload("res://growth.gd")
const Scale = preload("res://scale.gd")
const Magnitudes = preload("res://magnitudes.gd")

func _initialize() -> void:
	var run := Run.new()
	var total := 0
	var passed := true
	var late_prices: Array = []
	for stage in Growth.count():
		var opening := run.display_value(0)
		var balance := run.balance_text()
		run.advance()
		passed = passed and run.stage == stage and not run.ready() and not opening.is_empty()
		passed = passed and run.balance_text() == balance
		var target := run.target()
		if Growth.key(stage) == "busy_beaver":
			passed = passed and run.cost_text().contains("f[SVO](7)")
			passed = passed and run.balance_detail().contains("躍遷價 = 47,176,870 + 108×(")
			passed = passed and run.balance_detail().contains("(SSCG(TREE(3) + 7) − SSCG(TREE(3))) + 7×(")

		var gate := run._total(run._gain(stage, target, run._current_parameter()), target, false)
		var last_shown := Scale.zero()
		for i in target:
			if run.ready():
				passed = false
			passed = check_leap_display(run, stage, i, gate, last_shown) and passed
			last_shown = run._total(run._gain(stage, run.step, run._current_parameter()), run.step, true)
			run.grow()
		total += target
		passed = check_leap_display(run, stage, target, gate, last_shown) and passed
		late_prices.append(gate)
		passed = passed and run.ready() and not run.display_rule().is_empty()
		passed = check_public_amounts(run, "default threshold " + Growth.key(stage)) and passed
		if Growth.key(stage) == "graphs":
			passed = passed and run.balance_text() == "1.79799×10^951" and run.cost_text() == run.balance_text()
		if Growth.key(stage) == "tower":
			passed = passed and run.balance_text().begins_with("10↑↑")
		if stage + 1 < Growth.count():
			var quote := run.next_price()
			var cost := run.next_target()
			run.advance()
			passed = passed and run.target() == cost and run.display_value(cost) == quote
			if stage > 0:
				passed = passed and run.balance_text() == balance
		else:
			run.advance()
	passed = passed and run.won and total == 1497
	for i in range(Growth.count()): # late gate prices strictly increase from stage to stage
		if i > 0 and Growth.key(i) in Magnitudes.LATE_RUNGS and Scale.cmp(late_prices[i], late_prices[i - 1]) <= 0:
			push_error("gate price of %s does not exceed the one before" % Growth.key(i))
			passed = false
	for extra: int in [0, 1, 2, 5, 6, 13, 14, 1000]:
		run.reset()
		for i in (run.target() + extra):
			run.grow()
		var earned := int(extra >= 2) + int(extra >= 6) + int(extra >= 14)
		passed = passed and run.next_target() == Growth.safe_target(1, earned)
		run.advance()
		passed = passed and run.stage == 1 and run.step == 0 and not run.ready()
	run.reset()
	while Growth.key(run.stage) != "fib" and run.stage < Growth.count() - 1:
		for i in run.target():
			run.grow()
		run.advance()
	for i in 100:
		run.grow()
	passed = passed and not run.can_skip()
	run.grow()
	passed = passed and run.can_skip()
	passed = passed and not run.cost_text().contains("÷ 2")
	var skipped := run.stage + 2
	var before_shortcut := run.balance_text()
	run.advance()
	passed = passed and before_shortcut.contains("×10^")
	passed = passed and run.balance_text().contains("10^21")
	passed = passed and run.stage == skipped and run.target() == Growth.budget(skipped)
	passed = passed and run.display_value(0) == "3"
	passed = passed and run.balance_detail().contains("(F(103) − 498454011879264)")
	run.reset()
	while Growth.key(run.stage) != "tree" and run.stage < Growth.count() - 1:
		for i in run.target():
			run.grow()
		run.advance()
	for i in 1000:
		run.grow()
	run.advance()
	passed = passed and run.previous_record == "TREE(1001)" and run.display_value(0) == "SSCG(P)"
	passed = passed and run.balance_detail().contains("(TREE(1001) − TREE(3)) + 998×(")
	for i in run.target():
		run.grow()
	var graph_record := "SSCG(TREE(1001) + %d)" % run.step
	run.advance()
	passed = passed and run.previous_record == graph_record
	passed = passed and run.balance_detail().contains("(%s − SSCG(TREE(1001)))" % graph_record)
	run.reset()
	passed = passed and run.stage == 0 and run.step == 0 and not run.won
	passed = passed and run.previous_record.is_empty() and run.previous_title.is_empty()
	passed = passed and run.balance_text() == "1" and not run.balance_detail().contains("TREE(")
	passed = check_carried_balance() and passed
	passed = check_integer_prices() and passed
	passed = check_readable_balances() and passed
	passed = check_last_increments() and passed
	passed = check_large_carry() and passed
	passed = check_stage_jumps() and passed
	passed = check_decimal_scale() and passed
	passed = check_carry_pays_leap() and passed
	if passed:
		print("Ascend: %d series, %d taps, handoffs, credit, shortcut, carried balance and stage jumps OK" % [Growth.count(), total])
	else:
		push_error("Progression regression after %d normal taps" % total)
	quit(0 if passed else 1)


func check_carried_balance() -> bool:
	var run := Run.new()
	var passed := check_amount(run.balance_text(), 1.0, "opening polygon balance")
	passed = check_amount(run.cost_text(), 1.55, "marked polygon price") and passed
	for i in 2:
		run.grow()
	run.advance()
	passed = passed and run.stage == 0 and not run.ready()
	run.grow()
	passed = passed and run.ready()
	run.advance()
	passed = check_amount(run.balance_text(), 0, "polygon carry after paying") and passed
	passed = passed and run.display_value(0) == "0" and run.target() == 20
	run.grow()
	passed = check_amount(run.balance_text(), 1, "carry plus the first harmonic gain") and passed
	for i in 19:
		run.grow()
	passed = check_amount(run.cost_text(), 3.5977, "full harmonic gain, excluding the carry") and passed
	run.advance()
	passed = check_amount(run.balance_text(), 0, "balance after paying on time twice") and passed

	run.reset()
	for i in 5:
		run.grow()
	passed = check_amount(run.cost_text(), 1.55, "extra polygon growth does not raise the price") and passed
	run.advance()
	passed = check_amount(run.balance_text(), 0.0094, "extra polygon growth remains in the carry") and passed
	passed = passed and run.target() == 19
	for i in 21:
		run.grow()
	passed = check_amount(run.cost_text(), 3.5477, "next price uses the discounted gate") and passed
	run.advance()
	passed = check_amount(run.balance_text(), 0.1071, "extra harmonic growth survives the next full-price payment") and passed
	return passed and run.target() == 29


func check_amount(displayed: String, expected: float, scenario: String) -> bool:
	var amount := displayed.strip_edges().trim_prefix("≈").replace(",", "")
	var tolerance := 0.00005
	if amount.contains("×10^"):
		var scientific := amount.split("×10^")
		var exponent := int(scientific[1].replace("−", "-"))
		var mantissa := scientific[0]
		var decimals := mantissa.get_slice(".", 1).length()
		tolerance = 0.50001 * pow(10.0, exponent - decimals)
		amount = "%se%d" % [mantissa, exponent]
	if not amount.is_valid_float() or absf(float(amount) - expected) > tolerance:
		push_error("%s: expected %.4f, got %s" % [scenario, expected, displayed])
		return false
	return true


# In the integer chapter, even the cheapest discounted gate should exceed the
# preceding full-price gate. Compare the exact terms before display formatting.
func check_integer_prices() -> bool:
	var previous_full := 0
	for stage in Growth.count():
		if Growth.key(stage) == "golomb":
			previous_full = 1
		if previous_full == 0:
			continue
		var seed := Growth.value(stage, 0).to_int()
		var minimum := Growth.value(stage, Growth.safe_target(stage, 3)).to_int() - seed
		if minimum <= previous_full:
			push_error("%s gate %d follows %d" % [Growth.key(stage), minimum, previous_full])
			return false
		previous_full = Growth.value(stage, Growth.budget(stage)).to_int() - seed
		if Growth.key(stage) == "fib":
			return true
	return false


func check_readable_balances() -> bool:
	var run := Run.new()
	var passed := true
	for stage in Growth.count():
		var key := Growth.key(stage)
		var quota := run.target()
		for point in [0, quota, 1000000]:
			run.step = point
			var balance := run.balance_text()
			var compact := run.compact_balance()
			var compact_fee := run.compact_cost()
			for amount: String in [balance, compact, run.cost_text(), compact_fee]:
				if amount.is_empty() or (amount == "0" and point != 0) or amount.contains("Δ") or amount.contains("Q") or amount.begins_with("B1"):
					push_error("%s at %d: unreadable amount %s" % [key, point, amount])
					passed = false
			passed = passed and compact.length() <= 25 and compact_fee.length() <= 25
		if key == "harmonic":
			passed = check_amount(run.balance_text(), 14.3927, "million-step harmonic balance") and passed
		if key == "sandpile":
			passed = passed and run.balance_text() == "4.16668×10^16"
		if key == "tower_in_tower":
			passed = passed and run.compact_balance().begins_with("10↑↑(10↑↑")
		if key == "busy_beaver":
			passed = passed and run.compact_cost().contains("×")
		if key not in ["log_add", "plane_partitions", "tower_in_tower"]:
			run.step = quota
		run.advance()
		if key == "log_add":
			passed = check_amount(run.balance_text(), 18951172, "million-step carry into triangular") and passed
		if key == "tower_in_tower":
			passed = passed and run.balance_text().begins_with("10↑↑(10↑↑") and run.balance_detail().contains("2 ↑↑ (2 ↑↑ 1000001)")
	return passed

func check_last_increments() -> bool:
	var run := Run.new()
	var passed := true
	for stage in Growth.count():
		var gate := run.target()
		for point in [1, gate, 1000000]:
			run.step = point - 1
			run.grow()
			var delta := run.last_increment_text()
			if delta.is_empty() or delta == "—" or delta.begins_with("+") or delta.contains("Δ") or delta.contains("Q"):
				push_error("%s at %d: unreadable increment %s" % [Growth.key(stage), point, delta])
				passed = false
		match Growth.key(stage):
			"pi":
				run.step = 0
				passed = passed and run.balance_text() == "1" and run.compact_balance() == "1"
				run.step = 3
				passed = passed and run.balance_text() == "1.5607225761" and run.compact_balance() == run.balance_text()
				run.step = 58
				passed = passed and run.balance_text() == "1.5707963268" and run.compact_balance() == run.balance_text()
				passed = passed and run.last_increment_text() == "2.3327×10^−35"
			"harmonic":
				run.step = 3
				passed = passed and run.last_increment_text() == "0.3333"
			"golomb":
				run.step = 2
				passed = passed and run.last_increment_text() == "0"
				run.step = 1000000
				passed = passed and run.last_increment_text() == "0"
				run.step = 1000147
				passed = passed and run.last_increment_text() == "1"
			"wave":
				run.step = 1
				passed = passed and run.last_increment_text() == "4"
				run.step = 2
				passed = passed and run.last_increment_text() == "5"
			"triangular":
				run.step = 2
				passed = passed and run.last_increment_text() == "1"
				run.step = 3
				passed = passed and run.last_increment_text() == "4"
			"lattice_circle":
				run.step = 1
				passed = passed and run.last_increment_text() == "8"
				run.step = 1000000
				passed = passed and run.last_increment_text() == "4"
				passed = passed and (run.balance_text().begins_with("3.1416") or run.balance_text().begins_with("3.1416"))
			"fib":
				run.step = 10
				passed = passed and run.last_increment_text() == "55"
			"conway":
				run.step = 1
				passed = passed and run.last_increment_text() == "f[ω²](1)"
				passed = passed and run.balance_detail().contains("G(64)")
			"busy_beaver":
				run.step = 108
				passed = passed and run.last_increment_text().contains("f[SVO](7)")
				passed = passed and run._numeric_increment(stage, 108, "") == 47176763.0
			"rayo":
				run.step = 1000000
				passed = passed and run.last_increment_text() == "f[Ω](999999)"
				passed = passed and run.balance_text() == "f[Ω](1000000)"
			"square", "growing_power", "tower":
				# Adjacent tower layers: the increment is about the new term, never ≥0.
				run.step = {"square": 22, "growing_power": 9, "tower": 5}[Growth.key(stage)]
				passed = _expect(run.last_increment_text().begins_with("10"), "%s increment %s" % [Growth.key(stage), run.last_increment_text()]) and passed
		run.step = gate
		run.advance()
	return passed


func check_public_amounts(run: Run, scenario: String) -> bool:
	var valid := true
	for amount in [run.balance_text(), run.compact_balance(), run.cost_text(), run.compact_cost(), run.last_increment_text()]:
		var token := String(amount).replace("×10^−", "×10^")
		if _is_late_form(token):
			continue
		if token.is_empty() or token.contains("+") or token.contains("−") or token.contains("-") or token.contains("Δ") or token.contains("Q") or token.contains("(P") or token.begins_with("B1") or token.contains("≈") or token.contains("…"):
			push_error("%s: calculation leaked into HUD (%s)" % [scenario, amount])
			valid = false
	return valid


# The leap opens exactly when the shown balance reaches the shown price; late stages keep short
# strings and a balance that rises with every tap.
func check_leap_display(run: Run, stage: int, tap: int, gate: Dictionary, before: Dictionary) -> bool:
	if stage == 0 or run.won:
		return true
	var parameter := run._current_parameter()
	var balance := run._total(run._gain(stage, tap, parameter), tap, true)
	var covered := Scale.cmp(balance, gate) >= 0 or run.balance_text() == run.cost_text()
	if covered != run.ready():
		push_error("%s tap %d: shown balance %s vs price %s but ready=%s" % [Growth.key(stage), tap, run.balance_text(), run.cost_text(), run.ready()])
		return false
	if Growth.key(stage) in Magnitudes.LATE_RUNGS:
		for shown in [run.balance_text(), run.cost_text(), run.compact_balance(), run.compact_cost(), run.last_increment_text()]:
			if not _is_late_form(shown) and not _is_plain_sci(shown) and not _is_structure(shown):
				push_error("%s tap %d: %s is neither scientific, a 10-tower nor f[α](n)" % [Growth.key(stage), tap, shown])
				return false
			if shown.length() > (40 if _is_structure(shown) else 24):
				push_error("%s tap %d: %s is too long" % [Growth.key(stage), tap, shown])
				return false
		if tap > 0 and Scale.cmp(balance, before) <= 0:
			push_error("%s tap %d: balance %s does not exceed the previous tap" % [Growth.key(stage), tap, run.balance_text()])
			return false
	return true


# The one late grammar: [k×]f[α](n), α from Magnitudes.LEVELS, n the step.
func _is_late_form(text: String) -> bool:
	var re := RegEx.create_from_string("^([0-9]+×)?f\\[(%s)\\]\\([0-9]+\\)$" % "|".join(Magnitudes.LEVELS.map(func(l: String) -> String: return l.replace("^", "\\^").replace("+", "\\+"))))
	return re.search(text) != null


# 10^(…), 10↑↑…, 10↑↑↑…, 10↑{r}…: the stage's own structure with no arithmetic left in it.
func _is_structure(text: String) -> bool:
	return RegEx.create_from_string("^((10\\^)+\\(|10↑+|10↑\\{[0-9]+\\})[0-9.×^()↑]+\\)?$").search(text) != null


func _is_plain_sci(text: String) -> bool:
	return RegEx.create_from_string("^[0-9.]+(×10\\^−?[0-9]+)?$|^10\\^[0-9]+$").search(text) != null


func check_large_carry() -> bool:
	var run := Run.new()
	var passed := true
	while Growth.key(run.stage) != "graphs":
		run.step = run.target()
		run.advance()
	run.step = run.target() + 1
	var expected := run.balance_text()
	run.advance()
	for n in [0, 1, 10, 11]:
		run.step = n
		if not run.balance_text().contains("×10^975"):
			push_error("graphs surplus was lost next to %d square clicks: %s (graph balance %s)" % [n, run.balance_text(), expected])
			passed = false
	passed = passed and run.balance_detail().contains("(2^3240 − 2^3160)")
	run.reset()
	while Growth.key(run.stage) != "tree":
		run.step = run.target()
		run.advance()
	run.step = run.target() + 1000
	run.advance()
	var carried := run.balance_text()
	run.grow()
	passed = passed and carried.begins_with("f[Γ₀](") and run.balance_text() == carried
	passed = passed and run.balance_detail().contains("TREE(1003) − TREE(3)")
	return passed


func check_stage_jumps() -> bool:
	var normal := Run.new()
	var jumped := Run.new()
	for position in Growth.count():
		jumped.step = 1000000
		if not jumped.jump_to_stage(position) or _jump_state(jumped) != _jump_state(normal):
			push_error("Jump to %s did not match ordinary play at its opening" % Growth.key(position))
			return false
		jumped.advance()
		if jumped.stage != position or jumped.step != 0 or jumped.won:
			push_error("Jump to %s opened with an unlocked gate" % Growth.key(position))
			return false
		for i in normal.target():
			normal.grow()
			jumped.grow()
		if not jumped.ready() or _jump_state(jumped) != _jump_state(normal):
			push_error("Jump to %s cannot grow normally" % Growth.key(position))
			return false
		normal.advance()
		jumped.advance()
		if _jump_state(jumped) != _jump_state(normal):
			push_error("Jump to %s did not settle normally" % Growth.key(position))
			return false

	var completed := _jump_state(jumped)
	if not jumped.won or jumped.jump_to_stage(-1) or jumped.jump_to_stage(Growth.count()) or _jump_state(jumped) != completed:
		push_error("An invalid jump changed the completed run")
		return false
	if not jumped.jump_to_stage(0) or _jump_state(jumped) != _jump_state(Run.new()):
		push_error("Jumping backward from a completed run did not restore the opening")
		return false
	return true


func _jump_state(run: Run) -> Array:
	return [
		run.stage, run.step, run.won, run.ready(), run.target(), run.previous_record, run.previous_title,
		run.display_value(run.step), run.balance_text(), run.cost_text(), run.balance_detail(),
	]


# Base-ten scale: the two reference magnitudes, tower floors, overflow and monotone bounds.
func check_decimal_scale() -> bool:
	var passed := true
	passed = _expect(Scale.text(Scale.num(25000000.0)) == "2.5×10^7", "trim mantissa zeros") and passed
	var square := Scale.text(Scale.exp2(Scale.num(pow(2.0, 62.0))))
	var price := Scale.text(Scale.exp2(Scale.num(pow(2.0, 78.0))))
	passed = _expect(square == "10^(1.38826×10^18)", "2^(2^62) reads %s" % square) and passed
	passed = _expect(price == "10^(9.09807×10^22)", "2^(2^78) reads %s" % price) and passed
	passed = _expect(Scale.text(Scale.tower2(Scale.num(5.0))) == "2.00353×10^19728", "2↑↑5") and passed
	var power := Scale.text(Magnitudes.of(_stage_index("growing_power"), 78))
	passed = _expect(power == "10^(2.69307×10^116)", "growing_power n78 reads %s" % power) and passed
	var banned := ["≈", "…", "Δ", "Q"]
	var run := Run.new()
	var stage_count := Growth.count()
	for stage in stage_count:
		run.jump_to_stage(stage)
		run.advance()
		for point in [0, 1, 2, 78, 1000000, 1 << 62, Growth.INT_MAX]:
			run.step = point
			var shown := [run.balance_text(), run.compact_balance(), run.cost_text(), run.compact_cost(), run.last_increment_text()]
			for text: String in shown:
				for token: String in banned:
					if text.contains(token) or text.is_empty():
						passed = _expect(false, "%s at %d leaks '%s' in %s" % [Growth.key(stage), point, token, text])
			if point > 0 and run.compact_balance().length() > 25 and not run.compact_balance().begins_with("10↑"):
				passed = _expect(false, "%s at %d compact too long: %s" % [Growth.key(stage), point, run.compact_balance()])
	return passed


func _expect(condition: bool, message: String) -> bool:
	if not condition:
		push_error(message)
	return condition


func _stage_index(key: String) -> int:
	for stage in Growth.count():
		if Growth.key(stage) == key:
			return stage
	return -1

# A balance carried in that already covers the gate unlocks the leap at step 0; the rest carries on.
func check_carry_pays_leap() -> bool:
	var run := Run.new()
	var index := 0
	while Growth.key(index) != "rule90":
		index += 1
	run.jump_to_stage(index)
	var price := run._total(run._gain(index, run.target(), ""), run.target(), false).x as float
	run._carry = Scale.num(price + 100.5)
	var ok := run.step == 0 and run.ready()
	run.advance()
	ok = ok and run.stage == index + 1 and absf(run._carry.x - 100.5) < 1e-6
	run._carry = Scale.num(1.0)
	ok = ok and not run.ready()
	if not ok:
		push_error("carried balance must pay the leap early and keep the change")
	return ok
