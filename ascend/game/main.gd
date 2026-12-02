extends Control

const JourneyMark = preload("res://journey_mark.gd")
const Run = preload("res://run.gd")
const Growth = preload("res://growth.gd")
const Tower = preload("res://tower.gd")
const SupLabel = preload("res://sup_label.gd")
const I18n = preload("res://i18n.gd")
const THEME_MUSIC: AudioStreamOggVorbis = preload("res://music/ascend_theme.ogg")
# Sound -> volume in dB, kept under the music (-8 dB); the tap is the softest since it repeats.
const SFX_DB := {"tap": -18.0, "ready": -12.0, "leap": -10.0, "ascend": -9.0, "menu": -12.0, "deny": -10.0}
const WHITE := Color("#f0eee6")
const GOLD := Color("#e4cfa0")
const MUTED := Color("#a4a096")
const RULE := Color("#39372e")
const MIN_WINDOW_POINTS := Vector2i(320, 240)
const MIN_UI_ZOOM := 0.80
const REWIND_SECONDS := 5.0

var run := Run.new()
var replay_locked := false
var finish_tween: Tween
var rewind_tween: Tween
var reveal_from := 0.0 # journey fraction the ending reveal starts from
var text_font := SystemFont.new()
var numeric_font := SystemFont.new()
var keyboard_focus := false
var score_text := ""
var cost := ""
var progress_fraction := 0.0
var planned_score_height := 0.0
var reference_size := Vector2i.ZERO
var backing_scale := 1.0
var detail_content := ""
var finish_reveal := 0.0
var journey_final := Rect2()
var pointer_origin := Vector2.INF
var wash := 0.0 # displayed journey fraction behind the HUD
var surge := 0.0
var was_ready := false
var wash_tween: Tween
var surge_tween: Tween

@onready var advance: Button = $Advance
@onready var action_label: Label = $Advance/Action
@onready var price: Label = $Advance/Price
@onready var grow: Button = $Grow
@onready var score: Label = $Grow/Score
@onready var focus_mark: ColorRect = $Grow/Focus
@onready var stage_label: Label = $Stage
@onready var journey: JourneyMark = $Journey
@onready var gains: Control = $Gains
@onready var hint: Label = $Hint
@onready var tower: Tower = $Tower
@onready var ending: Label = $Ending
@onready var details: PanelContainer = $Details
@onready var detail_scroll: ScrollContainer = $Details/Scroll
@onready var detail_label: Label = $Details/Scroll/Content/Text
@onready var menu: ColorRect = $Menu
@onready var menu_panel: PanelContainer = $Menu/Panel
@onready var menu_title: Label = $Menu/Panel/Body/Title
@onready var menu_keys: GridContainer = $Menu/Panel/Body/Keys
@onready var menu_resume: Button = $Menu/Panel/Body/Resume
@onready var menu_jump: Button = $Menu/Panel/Body/Jump
@onready var menu_language: Button = $Menu/Panel/Body/Language
@onready var menu_music: Button = $Menu/Panel/Body/Music
@onready var menu_sfx: Button = $Menu/Panel/Body/Sfx
@onready var menu_quit: Button = $Menu/Panel/Body/Quit
var music := AudioStreamPlayer.new()
var music_on := false
var sfx := {} # name -> AudioStreamPlayer
var sfx_on := false
@onready var cheats: ColorRect = $Cheats
@onready var cheat_back: Button = $Cheats/Body/Header/Back
@onready var cheat_scroll: ScrollContainer = $Cheats/Body/Scroll
@onready var stage_grid: GridContainer = $Cheats/Body/Scroll/Stages

func _ready() -> void:
	OS.low_processor_usage_mode = true
	_configure_window()
	_style_controls()
	_setup_cheats()
	_setup_menu()
	_set_language(I18n.saved(), false)
	music.stream = THEME_MUSIC
	music.volume_db = -8.0
	add_child(music)
	# The AudioServer frees a stopped playback only after a later mix, so a quit right after
	# play leaks it. Start a moment in, only in the running game (not scenes tests embed),
	# and stop before quitting.
	music_on = I18n.music_on() and get_tree().current_scene == self
	for key: String in SFX_DB:
		var player := AudioStreamPlayer.new()
		player.stream = load("res://sfx/%s.ogg" % key)
		player.volume_db = SFX_DB[key]
		player.max_polyphony = 4
		add_child(player)
		sfx[key] = player
	sfx_on = I18n.sfx_on() and get_tree().current_scene == self # embedded test scenes stay silent too
	_label_music()
	get_tree().create_timer(1.0).timeout.connect(func() -> void:
		if music_on and not music.playing:
			music.play())
	get_tree().auto_accept_quit = false
	grow.pressed.connect(_grow_from_button)
	grow.focus_entered.connect(_show_focus)
	grow.focus_exited.connect(_show_focus)
	advance.pressed.connect(_advance_once)
	resized.connect(_layout)
	_layout()
	_refresh()

func _configure_window() -> void:
	var window := get_window()
	reference_size = window.content_scale_size
	# On macOS Godot window coordinates use the maximum backing scale across displays.
	if DisplayServer.get_name() == "macOS":
		backing_scale = DisplayServer.screen_get_max_scale()

	if not Engine.is_embedded_in_editor() and DisplayServer.get_name() != "headless":
		var minimum := Vector2i((Vector2(MIN_WINDOW_POINTS) * backing_scale).round())
		var usable := DisplayServer.screen_get_usable_rect(window.current_screen)
		var decoration := (DisplayServer.window_get_size_with_decorations() - window.size).max(Vector2i.ZERO)
		var available := usable.size - decoration
		var default_size := window.size == reference_size
		if available.x > 0 and available.y > 0:
			minimum = minimum.min(available)
		if not default_size:
			minimum = minimum.min(window.size)
		window.min_size = minimum

		if default_size and window.mode == Window.MODE_WINDOWED and available.x > 0 and available.y > 0:
			var desired := Vector2(reference_size) * backing_scale
			var fit := minf(1.0, minf(available.x / desired.x, available.y / desired.y))
			window.size = Vector2i((desired * fit).floor())
			if not OS.get_cmdline_args().has("--position"):
				var slack := usable.size - window.size - decoration
				window.position = usable.position + Vector2i((Vector2(slack) * 0.5).floor())

	window.size_changed.connect(_update_canvas_size)
	_update_canvas_size()

func _update_canvas_size() -> void:
	var window := get_window()
	if reference_size.x <= 0 or reference_size.y <= 0 or window.size.x <= 0 or window.size.y <= 0:
		return
	var in_points := Vector2(window.size) / backing_scale
	var fit := minf(in_points.x / reference_size.x, in_points.y / reference_size.y)
	# Smaller windows reflow at a readable scale instead of shrinking the same full-size canvas.
	var factor := minf(1.0, fit / MIN_UI_ZOOM)
	var canvas_reference := Vector2i((Vector2(reference_size) * factor).round()).max(Vector2i.ONE)
	if window.content_scale_size != canvas_reference:
		window.content_scale_size = canvas_reference

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F2 or (cheats.visible and event.keycode == KEY_ESCAPE):
			if cheats.visible:
				_close_cheats()
			else:
				_open_cheats()
			get_viewport().set_input_as_handled()
			return
	if cheats.visible or menu.visible:
		if event is InputEventMouseButton and event.pressed:
			keyboard_focus = false
		if menu.visible and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_F1]:
			_close_menu()
			if event.keycode == KEY_F1:
				_toggle_details()
			get_viewport().set_input_as_handled()
		return # Let the stage picker or menu handle navigation and activation.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pointer_origin = event.position
	elif event is InputEventKey or event is InputEventJoypadButton:
		pointer_origin = Vector2.INF
	if event is InputEventMouseButton and event.pressed:
		if details.visible:
			if not details.get_global_rect().has_point(event.position):
				details.hide()
				get_viewport().set_input_as_handled()
			return
		keyboard_focus = false
		_show_focus()
		if run.won and event.button_index == MOUSE_BUTTON_LEFT:
			_advance_once() # the ending has no buttons: a click replays like Enter
			get_viewport().set_input_as_handled()
			return
	if not event is InputEventKey:
		return
	if event.pressed and not event.echo:
		if event.keycode == KEY_TAB and not details.visible:
			keyboard_focus = true
			_show_focus()
		match event.keycode:
			KEY_ESCAPE:
				if details.visible:
					details.hide()
				else:
					_open_menu()
				get_viewport().set_input_as_handled()
				return
			KEY_F1:
				_toggle_details()
				get_viewport().set_input_as_handled()
				return
	if details.visible:
		if event.pressed and event.keycode in [KEY_UP, KEY_DOWN, KEY_PAGEUP, KEY_PAGEDOWN]:
			var stride := 24 if event.keycode in [KEY_UP, KEY_DOWN] else roundi(detail_scroll.size.y * 0.8)
			detail_scroll.scroll_vertical += -stride if event.keycode in [KEY_UP, KEY_PAGEUP] else stride
		get_viewport().set_input_as_handled()
		return
	if event.keycode not in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		return
	get_viewport().set_input_as_handled()
	if event.pressed and not event.echo:
		if event.keycode == KEY_SPACE:
			_grow_once()
		else:
			_advance_once()

func _setup_menu() -> void:
	var theme := Theme.new()
	theme.default_font = text_font
	theme.default_font_size = 17
	theme.set_stylebox("normal", "Button", _box(Color("#14110b"), RULE))
	theme.set_stylebox("hover", "Button", _box(Color("#232017"), GOLD))
	theme.set_stylebox("pressed", "Button", _box(Color("#2d2719"), GOLD))
	theme.set_stylebox("focus", "Button", advance.get_theme_stylebox("focus"))
	theme.set_color("font_color", "Button", WHITE)
	theme.set_color("font_hover_color", "Button", GOLD)
	theme.set_color("font_focus_color", "Button", GOLD)
	theme.set_color("font_pressed_color", "Button", GOLD)
	menu.theme = theme
	var panel := _box(Color("#12110d"), Color(GOLD, 0.45))
	panel.set_content_margin_all(24.0)
	panel.shadow_color = Color(0, 0, 0, 0.6)
	panel.shadow_size = 18
	menu_panel.add_theme_stylebox_override("panel", panel)
	_set_style(menu_title, text_font, 22, GOLD)
	menu.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and not menu_panel.get_global_rect().has_point(event.global_position):
			_close_menu())
	menu_resume.pressed.connect(_close_menu)
	menu_jump.pressed.connect(_open_cheats)
	menu_language.pressed.connect(func() -> void:
		_set_language("en" if _chinese() else "zh_TW")
		menu_language.grab_focus())
	menu_music.pressed.connect(func() -> void:
		_set_music(not music_on)
		_play("menu"))
	menu_sfx.pressed.connect(func() -> void: _set_sfx(not sfx_on))
	menu_quit.pressed.connect(_quit)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_quit()

func _quit() -> void:
	music.stop()
	for player: AudioStreamPlayer in sfx.values():
		player.stop()
	await get_tree().create_timer(0.2).timeout
	get_tree().quit()

func _set_music(on: bool, remember := true) -> void:
	music_on = on
	if not on:
		music.stop()
	elif not music.playing:
		music.play()
	if remember:
		I18n.save_music(on)
	_label_music()

func _label_music() -> void:
	menu_music.text = tr("音樂：開") if music_on else tr("音樂：關")
	menu_sfx.text = tr("音效：開") if sfx_on else tr("音效：關")

func _set_sfx(on: bool, remember := true) -> void:
	sfx_on = on
	if not on:
		for player: AudioStreamPlayer in sfx.values():
			player.stop()
	if remember:
		I18n.save_sfx(on)
	_label_music()
	_play("menu")

func _play(key: String, pitch := 1.0) -> void:
	if sfx_on:
		sfx[key].pitch_scale = pitch
		sfx[key].play()

func _chinese() -> bool:
	return TranslationServer.get_locale().begins_with("zh")

func _set_language(locale: String, remember := true) -> void:
	I18n.apply(locale)
	if remember:
		I18n.save(locale)
	for button: Button in stage_grid.get_children():
		button.text = Growth.title(button.get_index())
	journey.accessibility_name = tr("整局完成度")
	# Name each language in itself so either reader can find the switch.
	menu_language.text = "English" if _chinese() else "中文"
	_label_music()
	if details.visible:
		details.hide()
	if menu.visible:
		_fill_menu()
	_refresh()

func _fill_menu() -> void:
	for child in menu_keys.get_children():
		menu_keys.remove_child(child)
		child.queue_free()
	# Only shortcuts without a button below.
	var rows := [["Enter", "再玩"]] if run.won else [[tr("空白鍵"), "成長"], ["Enter", "躍遷"], ["F1", "數列詳情"]]
	var cap := _box(Color("#1c1a14"), RULE)
	cap.set_content_margin(SIDE_LEFT, 8.0)
	cap.set_content_margin(SIDE_RIGHT, 8.0)
	for row in rows:
		var key := Label.new()
		key.text = row[0]
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key.add_theme_stylebox_override("normal", cap)
		_set_style(key, numeric_font, 13, MUTED)
		var action := Label.new()
		action.text = tr(row[1])
		_set_style(action, text_font, 15, WHITE)
		menu_keys.add_child(key)
		menu_keys.add_child(action)
	_layout_menu()

func _layout_menu() -> void:
	# Short windows keep only the buttons.
	menu_keys.visible = size.y >= 440.0
	$Menu/Panel/Body/Rule.visible = menu_keys.visible
	menu_jump.visible = not run.won
	menu_panel.custom_minimum_size.x = minf(size.x - 28.0, 320.0)
	menu_panel.reset_size()
	menu_panel.position = ((size - menu_panel.size) * 0.5).round()

func _open_menu() -> void:
	details.hide()
	_clear_gains()
	pointer_origin = Vector2.INF
	grow.focus_mode = Control.FOCUS_NONE
	advance.focus_mode = Control.FOCUS_NONE
	_fill_menu()
	menu.show()
	_play("menu")
	menu_resume.grab_focus()

func _close_menu() -> void:
	menu.hide()
	_play("menu", 0.84)
	_restore_play_focus()

func _setup_cheats() -> void:
	var theme := Theme.new()
	theme.default_font = text_font
	theme.default_font_size = 26
	theme.set_stylebox("focus", "Button", advance.get_theme_stylebox("focus"))
	theme.set_color("font_color", "Button", WHITE)
	cheats.theme = theme
	cheat_back.pressed.connect(_close_cheats)
	for index in Growth.count():
		var button := Button.new()
		button.text = Growth.title(index)
		button.flat = true
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size.y = 62
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_jump_to_stage.bind(index))
		stage_grid.add_child(button)

func _open_cheats() -> void:
	details.hide()
	menu.hide()
	_clear_gains()
	pointer_origin = Vector2.INF
	grow.focus_mode = Control.FOCUS_NONE
	advance.focus_mode = Control.FOCUS_NONE
	cheats.show()
	for button: Button in stage_grid.get_children():
		button.add_theme_color_override("font_color", GOLD if button.get_index() == run.stage else WHITE)
	var current := stage_grid.get_child(run.stage) as Button
	current.grab_focus()
	cheat_scroll.call_deferred("ensure_control_visible", current)

func _close_cheats() -> void:
	cheats.hide()
	_restore_play_focus()

func _restore_play_focus() -> void:
	grow.focus_mode = Control.FOCUS_ALL
	advance.focus_mode = Control.FOCUS_ALL
	if not run.won:
		grow.grab_focus()

func _jump_to_stage(index: int) -> void:
	if not run.jump_to_stage(index):
		return
	_stop_ending()
	replay_locked = false
	_set_finish_reveal(0.0)
	_refresh()
	_close_cheats()

func _grow_from_button() -> void:
	_grow_once(pointer_origin)
	pointer_origin = Vector2.INF

func _grow_once(origin := Vector2.INF) -> void:
	if run.won:
		return
	var was_affordable := run.ready()
	run.grow()
	if run.ready() and not was_affordable:
		_play("ready")
	else:
		_play("tap", randf_range(0.94, 1.06))
	_refresh()
	if not origin.is_finite():
		var rect := score.get_global_rect()
		origin = rect.position + rect.size * Vector2(0.70, 0.24)
	_float_gain(origin)

func _clear_gains() -> void:
	for label in gains.get_children():
		label.hide()
		label.queue_free()

func _float_gain(origin: Vector2) -> void:
	var label: Label = SupLabel.new()
	label.text = _fit_amount(_gain_text, size.x - 16.0, 16)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set_style(label, numeric_font, _font_size(numeric_font, label.text, size.x - 16.0, 22, 12), GOLD)
	label.add_theme_constant_override("outline_size", 3)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	gains.add_child(label)
	label.reset_size()

	var reduced := tower._reduced()
	var spread := float((run.step % 3) - 1) * 12.0
	var start := origin + Vector2(spread - label.size.x * 0.5, -label.size.y - 8.0)
	var top := advance.get_rect().end.y + 4.0
	var last := (size - label.size - Vector2(8, 4)).max(Vector2(8.0, top))
	var first_y := top if reduced else minf(top + 20.0, last.y)
	label.position = start.clamp(Vector2(8.0, first_y), last)
	var tween := label.create_tween().set_parallel(true)
	if not reduced:
		tween.tween_property(label, "position:y", maxf(top, label.position.y - 50.0), 0.68).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.40).set_delay(0.28)
	tween.chain().tween_callback(label.queue_free)

func _advance_once() -> void:
	if run.won:
		if rewind_tween:
			rewind_tween.custom_step(REWIND_SECONDS) # Enter skips the rewind to the crystal
			return
		if replay_locked:
			return
		_stop_ending()
		run.reset()
	elif run.ready():
		var skipping := run.can_skip()
		run.advance()
		_play("ascend" if run.won else "leap", 1.12 if skipping else 1.0)
		if run.won:
			replay_locked = true
			get_tree().create_timer(0.75).timeout.connect(_unlock_replay)
	else:
		_play("deny")
		return
	_clear_gains()
	_refresh()

# Ascend plays the whole climb backwards, Rayo down to the first polygon, then the crystal traces itself.
func _start_rewind() -> void:
	reveal_from = 0.0
	journey.spin = true
	_set_finish_reveal(0.0)
	tower.visible = true
	stage_label.visible = true
	rewind_tween = create_tween()
	rewind_tween.tween_method(_set_rewind, 0.0, 1.0, REWIND_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	rewind_tween.tween_callback(_finish_rewind)

func _set_rewind(value: float) -> void:
	var at := clampf((1.0 - value) * Growth.count(), 0.0, Growth.count())
	var stage := clampi(floori(at), 0, Growth.count() - 1)
	_clip_tower(stage)
	tower.hold(stage, roundi((at - stage) * Growth.budget(stage)))
	stage_label.text = Growth.title(stage)
	stage_label.add_theme_font_size_override("font_size", _font_size(text_font, stage_label.text, stage_label.size.x, 28, 15))
	wash = journey.BEFORE_FINISH * at / Growth.count()
	queue_redraw()

func _finish_rewind() -> void:
	rewind_tween = null
	tower.visible = false
	stage_label.visible = false
	finish_tween = create_tween()
	finish_tween.tween_method(_set_finish_reveal, 0.0, 1.0, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _stop_ending() -> void:
	for tween in [rewind_tween, finish_tween]:
		if tween and tween.is_valid():
			tween.kill()
	rewind_tween = null
	finish_tween = null

func _clip_tower(stage: int) -> void:
	tower.clip_contents = Growth.key(stage) not in ["harmonic", "inverse_sqrt", "golomb", "log_add", "triangular", "rule90", "primes"]

func _unlock_replay() -> void:
	replay_locked = false
	_refresh()

func _refresh() -> void:
	var just_won := run.won and not ending.visible
	for item in [grow, stage_label, hint, tower, price, advance]:
		item.visible = not run.won or (rewind_tween != null and item in [stage_label, tower])
	ending.visible = run.won
	if run.won:
		if wash_tween:
			wash_tween.kill()
		_stop_surge()
		was_ready = false
		if just_won:
			if tower._reduced():
				reveal_from = journey.BEFORE_FINISH
				journey.spin = false
				_set_finish_reveal(1.0)
			else:
				_start_rewind()
		action_label.text = tr("再玩")
		advance.accessibility_name = action_label.text
		advance.disabled = replay_locked
		return

	score_text = run.balance_text().trim_prefix("≈")
	var target := run.target()
	var ready := run.ready()
	var last := run.stage == Growth.count() - 1
	cost = "" if last else run.cost_text().trim_prefix("≈")
	price.visible = not cost.is_empty()
	var skip := run.can_skip()
	advance.disabled = not ready
	action_label.text = "Ascend" if last else tr("躍遷")
	action_label.add_theme_color_override("font_color", GOLD if ready else MUTED)
	stage_label.text = Growth.title(run.stage)
	grow.accessibility_name = tr("成長，餘額 %s，整局第 %d / %d 系") % [score_text, run.stage + 1, Growth.count()]
	advance.accessibility_name = "Ascend" if last else tr("躍遷，扣除 %s") % cost
	hint.text = tr("躍遷將跳過%s") % Growth.title(run.stage + 1) if skip else ""

	progress_fraction = clampf(float(run.step) / maxf(1.0, float(target)), 0.0, 1.0)
	if finish_reveal > 0.0:
		_set_finish_reveal(0.0)
	journey.progress = journey.BEFORE_FINISH * (run.stage + progress_fraction) / Growth.count()
	_move_wash(journey.progress, ready)
	_clip_tower(run.stage)
	tower.show_progress(run.stage, run.step, target)
	_fit_text()
	_show_focus()

func _move_wash(target: float, ready: bool) -> void:
	if wash_tween:
		wash_tween.kill()
	if not ready or tower._reduced():
		_stop_surge()
	if tower._reduced():
		wash = target
	else:
		wash_tween = create_tween()
		wash_tween.tween_method(_set_wash, wash, target, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		if ready and not was_ready:
			surge = 1.0
			surge_tween = create_tween() # separate, so later taps never freeze the flash
			surge_tween.tween_method(_set_surge, 1.0, 0.0, 0.6)
	was_ready = ready
	queue_redraw()

func _stop_surge() -> void:
	if surge_tween:
		surge_tween.kill()
	surge = 0.0

func _set_wash(value: float) -> void:
	wash = value
	queue_redraw()

func _set_surge(value: float) -> void:
	surge = value
	queue_redraw()

func _draw() -> void:
	if wash <= 0.0:
		return
	var rise := size.y * lerpf(0.9, 1.0, finish_reveal) * wash
	var top := size.y - rise
	draw_rect(Rect2(0.0, top, size.x, rise), Color(GOLD, 0.07))
	if run.won:
		return
	var slice := minf(rise, size.y * 0.9 / Growth.count())
	var edge := Color(GOLD, 0.38 + 0.4 * surge if run.ready() else 0.22)
	draw_rect(Rect2(0.0, top, size.x, slice), Color(GOLD, 0.06 + 0.18 * surge + (0.04 if run.ready() else 0.0)))
	draw_rect(Rect2(0.0, top, size.x, 2.0), edge)

func _toggle_details() -> void:
	if run.won or details.visible:
		details.hide()
		return
	var target := run.target()
	var is_final := run.stage == Growth.count() - 1
	var ready := run.ready()
	var destination := run.stage + (2 if run.can_skip() else 1)
	var leap_info := "Ascend" if is_final else tr("躍遷至 %s　·　扣除 %s") % [Growth.title(destination), cost]
	var requirement := tr("　·　已解鎖") if ready else ""
	if not ready and run.step >= target:
		requirement = tr("　·　餘額不足")
	leap_info += "\n" + tr("本系 %d / %d 下%s") % [run.step, target, requirement]
	var skip_price := run.skip_price()
	if not skip_price.is_empty() and not run.can_skip():
		leap_info += "\n" + tr("本系跨過 %s 可跳過下一系") % skip_price
	var stage_record := ""
	if not run.previous_record.is_empty():
		stage_record = "\n" + tr("上系 %s　%s") % [tr(run.previous_title), run.previous_record]
	var comparison := run.comparison()
	var comparison_line := "" if comparison.is_empty() else "\n" + comparison
	var rule := run.display_rule()
	if run.stage == 0:
		rule += "\n" + Growth.value(0, run.step)
	var growth_info := "%s%s%s\n\n%s" % [rule, stage_record, comparison_line, run.balance_detail()]
	detail_content = leap_info + "\n\n" + growth_info + "\n\n" + tr("畫面數字以 10 為底取近似值；10↑↑h 是 h 層高的 10 次方塔，多一個 ↑ 就多一層疊代；f[α](n) 是快速成長階層第 α 層在第 n 步，α 愈大長得愈快。")
	_layout_details(0)
	details.show()

func _layout_details(scroll_position: int) -> void:
	var content_width := minf(size.x - 28.0, 660.0)
	var line_width := roundi(content_width - 46.0)
	detail_label.text = _wrap_details(detail_content, line_width)
	var available_height := minf(size.y * 0.46, 234.0)
	var panel_height := minf(available_height, 30.0 + detail_label.text.get_slice_count("\n") * 20.0)
	var top := size.y - panel_height - 14.0
	_place(details, (size.x - content_width) / 2.0, top, content_width, panel_height)
	detail_scroll.set_deferred("scroll_vertical", scroll_position)

func _wrap_details(content: String, limit: float) -> String:
	var lines := PackedStringArray()
	var by_word := not _chinese()
	for paragraph in content.split("\n"):
		var line := ""
		for character in paragraph:
			var candidate := line + character
			if not line.is_empty() and _measure(text_font, candidate, 14) > limit:
				var cut := line.rfind(" ") if by_word else -1
				if by_word and character == " ":
					lines.append(line)
					line = ""
				elif cut > 0:
					lines.append(line.left(cut))
					line = line.substr(cut + 1) + character
				else:
					lines.append(line)
					line = character
			else:
				line = candidate
		lines.append(line)
	return "\n".join(lines)

func _show_focus() -> void:
	focus_mark.visible = not run.won and keyboard_focus and grow.has_focus()

func _set_finish_reveal(value: float) -> void:
	finish_reveal = value
	if run.won and not rewind_tween:
		wash = lerpf(reveal_from, 1.0, value)
	queue_redraw()
	journey.visible = run.won # the wash carries total progress in play; the crystal is the ending emblem
	journey.modulate.a = value
	ending.modulate.a = value
	journey.position = journey_final.position
	journey.size = journey_final.size
	if run.won:
		journey.progress = lerpf(reveal_from, 1.0, value)

func _layout() -> void:
	_clear_gains()
	var width := size.x
	var height := size.y
	stage_grid.columns = clampi(floori((width - 50.0) / 290.0), 1, 3)
	var margin := clampf(minf(width, height) * 0.06, 13.0, 48.0)
	var frame_width := minf(width, maxf(1040.0, height * 1.75))
	var left := (width - frame_width) * 0.5 + margin
	var content_width := frame_width - 2.0 * margin
	var header_height := clampf(height * 0.118, 57.0, 96.0)
	var leap_width := clampf(content_width * 0.34, 144.0, 330.0)
	var score_top := margin + header_height + clampf(height * 0.045, 10.0, 48.0)
	var score_height := clampf((height - score_top) * 0.30, 58.0, 178.0)
	var art_top := score_top + score_height + 26.0
	var bottom := height - margin

	var title_width := content_width - leap_width - 16.0
	_place(stage_label, left, margin, title_width, header_height)
	_place(advance, left + content_width - leap_width, margin, leap_width, header_height)
	_place(action_label, 14.0, header_height * 0.13, leap_width - 28.0, header_height * 0.40)
	_place(price, 14.0, header_height * 0.53, leap_width - 28.0, header_height * 0.29)
	_place(grow, left, score_top, content_width, bottom - score_top)
	planned_score_height = roundf(score_height)
	# Clear the old line minimum before shrinking the label on window resize.
	score.add_theme_font_size_override("font_size", 23)
	_place(score, 0.0, 0.0, content_width, planned_score_height)
	_place(focus_mark, (content_width - 26.0) / 2.0, score_height + 1.0, 26.0, 2.0)
	_place(hint, left, score_top + score_height + 7.0, content_width, 18.0)
	# Art runs into the bottom margin; the tower still keeps its own floor gap.
	var art_bottom := height - margin * 0.35
	_place(tower, left, art_top, content_width, maxf(0.0, art_bottom - art_top))
	tower.stack_headroom = tower.position.y
	tower.grid_side_room = tower.position.x
	tower.queue_redraw()
	var room := bottom - score_top
	var crystal_side := clampf(room * 0.5, 40.0, 260.0)
	var caption_height := minf(64.0, room * 0.25)
	var crystal_top := score_top + (room - crystal_side - 12.0 - caption_height) * 0.5
	journey_final = Rect2((width - crystal_side) * 0.5, crystal_top, crystal_side, crystal_side)
	_set_finish_reveal(finish_reveal)
	_place(ending, left, crystal_top + crystal_side + 12.0, content_width, caption_height)
	if details.visible:
		_layout_details(detail_scroll.scroll_vertical)
	if menu.visible:
		_layout_menu()
	_fit_text()

func _place(item: Control, x: float, y: float, width: float, height: float) -> void:
	var origin := Vector2(x, y).round()
	item.position = origin
	item.size = Vector2(x + width, y + height).round() - origin

# Widest text that fits at `smallest` px; `get_text(chars)` drops decimals as chars shrinks.
func _fit_amount(get_text: Callable, max_width: float, smallest: int) -> String:
	var result: String = get_text.call(52)
	while _measure(numeric_font, result, smallest) > max_width and result.length() > 4:
		var shorter: String = get_text.call(result.length() - 1)
		if shorter.length() >= result.length():
			break
		result = shorter
	return result

func _gain_text(chars: int) -> String:
	var amount := run.last_increment_text(chars).trim_prefix("≈")
	return amount if amount == "—" else "+" + amount

func _compact(value: String, max_width: float, smallest: int, getter: Callable) -> String:
	if _measure(numeric_font, value, smallest) <= max_width:
		return value
	return _fit_amount(getter, max_width, smallest)


func _fit_text() -> void:
	var score_width := maxf(1.0, score.size.x - 14.0)
	score.text = _compact(score_text, score_width, 28, func(w: int) -> String: return run.compact_balance(w).trim_prefix("≈"))
	var score_max := maxi(23, mini(146, floori(planned_score_height * 0.84)))
	var pixels := _font_size(numeric_font, score.text, score_width, score_max, 23)
	while pixels > 23 and SupLabel.measure(numeric_font, score.text, pixels).y > planned_score_height - 2.0:
		pixels -= 1
	score.add_theme_font_size_override("font_size", pixels)
	score.size.y = planned_score_height
	var cost_width := maxf(1.0, price.size.x - 4.0)
	price.text = "" if cost.is_empty() else _compact(cost, cost_width, 15, func(w: int) -> String: return run.compact_cost(w).trim_prefix("≈"))
	price.add_theme_font_size_override("font_size", _font_size(numeric_font, price.text, cost_width, 19, 12))
	stage_label.add_theme_font_size_override("font_size", _font_size(text_font, stage_label.text, stage_label.size.x, 28, 15))
	action_label.add_theme_font_size_override("font_size", clampi(floori(advance.size.y * 0.30), 19, 28))

func _font_size(font: Font, value: String, width: float, preferred: int, smallest: int) -> int:
	return clampi(floori(float(preferred) * width / maxf(1.0, _measure(font, value, preferred))), smallest, preferred)

func _measure(font: Font, value: String, pixels: int) -> float:
	if font == numeric_font:
		return SupLabel.measure(font, value, pixels).x
	return font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1.0, pixels).x

func _set_style(item: Label, font: Font, pixels: int, color: Color) -> void:
	item.add_theme_font_override("font", font)
	item.add_theme_font_size_override("font_size", pixels)
	item.add_theme_color_override("font_color", color)

func _box(fill: Color, border: Color, border_width: int = 1) -> StyleBoxFlat:
	var result := StyleBoxFlat.new()
	result.bg_color = fill
	result.border_color = border
	result.set_border_width_all(border_width)
	return result

func _style_controls() -> void:
	text_font.font_names = PackedStringArray(["PingFang TC", "Noto Sans CJK TC", "Microsoft JhengHei"])
	numeric_font.font_names = PackedStringArray(["Menlo", "Consolas", "monospace"])
	numeric_font.font_weight = 700
	for item in [stage_label, action_label, price, hint, score]:
		item.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_set_style(stage_label, text_font, 28, WHITE)
	stage_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_set_style(action_label, text_font, 22, GOLD)
	_set_style(price, numeric_font, 16, MUTED)
	_set_style(hint, text_font, 13, MUTED)
	_set_style(score, numeric_font, 96, WHITE)
	_set_style(ending, text_font, 36, WHITE)
	_set_style(detail_label, text_font, 14, WHITE)
	var empty := StyleBoxEmpty.new()
	for style in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		grow.add_theme_stylebox_override(style, empty)
	advance.add_theme_stylebox_override("normal", _box(Color("#14110b"), GOLD))
	advance.add_theme_stylebox_override("hover", _box(Color("#232017"), GOLD))
	advance.add_theme_stylebox_override("pressed", _box(Color("#2d2719"), GOLD))
	advance.add_theme_stylebox_override("disabled", _box(Color("#0c0b08"), RULE))
	var focus := _box(Color.TRANSPARENT, GOLD, 2)
	focus.draw_center = false
	advance.add_theme_stylebox_override("focus", focus)
	var explanation := _box(Color("#12110d"), RULE)
	for side in [SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM, SIDE_LEFT]:
		explanation.set_content_margin(side, 14.0)
	details.add_theme_stylebox_override("panel", explanation)
