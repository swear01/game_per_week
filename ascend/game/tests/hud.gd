extends SceneTree

const Main = preload("res://main.tscn")
var errors := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	root.size = Vector2i(960, 700)
	var game = Main.instantiate()
	root.add_child(game)
	game._set_language("zh_TW", false)
	await process_frame
	_check(game.price.text == "1.55" and game.score.text == "1", "opening price and unpadded balance")
	_check(game.hint.text.is_empty(), "opening has no instructional caption")
	game.grow.grab_focus()
	_key(KEY_SHIFT)
	_check(not game.focus_mark.visible and game.run.step == 0, "Shift alone leaves the play screen alone")
	_key(KEY_ESCAPE)
	_check(game.menu.visible and game.menu_resume.has_focus(), "Esc opens the pause menu")
	_key(KEY_SPACE)
	_check(game.run.step == 0, "input stays in the menu")
	_key(KEY_F1)
	_check(game.details.visible and not game.menu.visible, "F1 from the menu opens details")
	_key(KEY_ESCAPE)
	_key(KEY_SPACE)
	_check(not game.details.visible and game.gains.get_child_count() == 1 and game.gains.get_child(-1).text.contains("+"), "grow shows the increment")
	_check(game.score.text == "1.4142135624", "first polygon step rounds to ten decimal places")
	game.run.step = 57
	_key(KEY_SPACE)
	_check(game.score.text == "1.5707963268" and game.gains.get_child(-1).text.contains("35"), "polygon stays decimal and gain remains visible at step 58")
	_check(not game.gains.get_child(-1).text.contains("≈") and not game.price.text.contains("≈"), "ordinary rounding stays off the HUD")
	_key(KEY_ENTER)
	_check(game.run.stage == 1 and not game.gains.get_child(-1).visible and game.journey.progress > 0.0, "leap clears the previous gain")
	game.run.stage = 4
	game.run.step = 0
	game._refresh()
	_key(KEY_SPACE)
	_key(KEY_SPACE)
	_check(game.gains.get_child(-2).text == "+4" and game.gains.get_child(-1).text == "+5", "rapid taps create separate gains")
	await create_timer(0.8).timeout
	_check(game.gains.get_child_count() == 0, "gains expire without input")
	_check(game.grow.tooltip_text.is_empty() and game.advance.tooltip_text.is_empty(), "no shortcut tooltips during play")
	game.run.reset()
	game.run.stage = 5
	game.run.step = 0
	game._refresh()
	var floor_wash: float = game.wash
	game.run.step = game.run.target()
	game._refresh()
	await create_timer(0.7).timeout
	_check(game.wash > floor_wash and game.was_ready and game.surge == 0.0, "reaching the threshold advances the wash and settles")
	game.run.step = game.run.target() - 1
	game._refresh()
	game.run.step = game.run.target()
	game._refresh()
	_check(game.surge == 1.0, "a fresh threshold flashes")
	for i in 6: # 5Hz taps past the threshold must not freeze the flash
		await create_timer(0.2).timeout
		game._grow_once()
	await create_timer(0.3).timeout
	_check(game.surge == 0.0 and game.run.ready(), "the flash fades despite continued taps")
	game.run.reset()
	game.run.stage = 21 # Single power tower, step 78 is 2↑↑79.
	game.run.step = 78
	game._refresh()
	_check(game.score.text.begins_with("f[4](") and game.price.text.begins_with("f[4]("), "tower stage reads f[α](n)")
	game.run.stage = game.Growth.count() - 1
	game.run.step = game.run.target()
	game._refresh()
	_check(game.journey.progress < 1.0 and not game.ending.visible, "the last seam awaits Ascend")
	await create_timer(0.5).timeout
	_check(is_equal_approx(game.wash, game.journey.progress) and not game.has_node("Advance/Track"), "background wash is the one total-progress cue")
	_key(KEY_ENTER)
	await create_timer(1.0).timeout
	_check(game.tower.visible and game.tower.series < game.Growth.count() - 1 and game.ending.modulate.a == 0.0, "Ascend rewinds the climb before the crystal")
	_key(KEY_ENTER)
	_check(game.run.won and not game.tower.visible and game.rewind_tween == null, "Enter skips the rewind instead of replaying")
	await create_timer(1.3).timeout
	_check(game.ending.visible and not game.advance.visible and game.ending.text == "ASCEND" and game.journey.progress == 1.0 and is_equal_approx(game.wash, 1.0), "the finished crystal accompanies the ending")
	_key(KEY_ENTER)
	_check(game.journey.progress == 0.0 and game.score.text == "1" and game.hint.text.is_empty(), "replay starts fresh")
	await create_timer(0.5).timeout
	_check(game.wash == 0.0 and game.surge == 0.0 and not game.was_ready, "replay resets the wash and flash")
	_key(KEY_F2)
	_check(game.cheats.visible and game.stage_grid.get_child_count() == game.Growth.count(), "F2 opens the stage picker")
	_key(KEY_ESCAPE)
	_check(not game.cheats.visible and game.run.stage == 0 and game.run.step == 0, "cancel preserves the run")
	_key(KEY_ESCAPE)
	_check(game.menu_jump.is_visible_in_tree(), "the pause menu provides a jump button")
	game.menu_jump.pressed.emit()
	var rule_button := game.stage_grid.get_child(7) as Button
	rule_button.grab_focus()
	_key(KEY_ENTER)
	_check(not game.cheats.visible and game.Growth.key(game.run.stage) == "rule90" and game.run.step == 0, "keyboard selection starts Rule 90")
	_key(KEY_SPACE)
	_check(game.run.step == 1, "growth works after a jump")
	game._set_language("en", false)
	_check(game.stage_label.text == "Rule 90" and game.menu_language.text == "中文", "English switch retitles the HUD")
	_key(KEY_ESCAPE)
	_check(game.menu.visible and game.menu_title.text == "暫停" and game.menu_resume.has_focus(), "menu opens in English")
	_key(KEY_ESCAPE)
	game._set_language("zh_TW", false)
	_check(game.stage_label.text == "Rule 90 亮點", "Chinese switch restores titles")
	print("HUD checks: %d failures" % errors)
	quit(int(errors != 0))

func _key(key: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = pressed
		root.push_input(event)

func _check(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL ", label)
