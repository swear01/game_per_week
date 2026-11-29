extends SceneTree
# Sound effects load, play on game events, stay silent when off, and the Esc menu toggle persists.

const Main = preload("res://main.tscn")
const I18n = preload("res://i18n.gd")
var errors := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var original := FileAccess.get_file_as_string(I18n.SETTINGS)
	I18n.save_music(false)
	I18n.save_sfx(true)
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	change_scene_to_packed(Main)
	await scene_changed
	var game = current_scene
	game._set_language("zh_TW", false)
	for key: String in game.SFX_DB:
		var player: AudioStreamPlayer = game.sfx[key]
		_check(player.stream is AudioStreamOggVorbis and not player.stream.loop and player.stream.get_length() > 0.1, key + " loads as a one-shot")
		_check(player.volume_db < game.music.volume_db, key + " sits under the music")
	_check(game.sfx_on and game.menu_sfx.text == "音效：開", "on by default, Chinese label")
	game._grow_once()
	_check(game.sfx["tap"].playing and absf(game.sfx["tap"].pitch_scale - 1.0) <= 0.06, "tap plays with slight pitch")
	game._advance_once()
	_check(game.sfx["deny"].playing, "an unaffordable leap sounds denied")
	while not game.run.ready():
		game._grow_once()
	_check(game.sfx["ready"].playing, "affordable leap chimes")
	game._advance_once()
	_check(game.sfx["leap"].playing, "leap plays")
	game._open_menu()
	_check(game.sfx["menu"].playing, "menu open plays")
	game.menu_sfx.pressed.emit()
	_check(not game.sfx_on and game.menu_sfx.text == "音效：關" and not I18n.sfx_on(), "toggle off relabels and persists")
	_check(game.sfx.values().all(func(p: AudioStreamPlayer) -> bool: return not p.playing), "turning off stops every sound")
	game._set_language("en", false)
	_check(game.menu_sfx.text == "Sound effects: Off", "English label shows off")
	game._close_menu()
	game._grow_once()
	game._advance_once()
	_check(game.sfx.values().all(func(p: AudioStreamPlayer) -> bool: return not p.playing), "nothing plays when off")
	game.menu_sfx.pressed.emit()
	_check(game.sfx_on and I18n.sfx_on() and game.menu_sfx.text == "Sound effects: On", "toggle back on persists")
	for player: AudioStreamPlayer in game.sfx.values():
		player.stop()
	await create_timer(0.2).timeout
	I18n.save_sfx(false)
	change_scene_to_packed(Main)
	await scene_changed
	_check(not current_scene.sfx_on and current_scene.menu_sfx.text == I18n.t("音效：關"), "saved off is honoured on launch")
	I18n.save_sfx(true)
	var embedded = Main.instantiate()
	root.add_child(embedded)
	embedded._grow_once()
	_check(not embedded.sfx["tap"].playing, "scenes embedded by tests stay silent")
	# The AudioServer frees a stopped playback only after a mix; give it time so nothing leaks.
	await create_timer(0.2).timeout
	var restore := FileAccess.open(I18n.SETTINGS, FileAccess.WRITE)
	restore.store_string(original)
	restore.close()
	print("sfx checks: %d failed" % errors)
	quit(errors)

func _check(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		push_error("FAIL: " + label)
