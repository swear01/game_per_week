extends SceneTree
# The Esc menu music toggle flips playback, relabels in both languages and persists.

const Main = preload("res://main.tscn")
const I18n = preload("res://i18n.gd")
var errors := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var original := FileAccess.get_file_as_string(I18n.SETTINGS)
	I18n.save_music(true)
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var game = Main.instantiate()
	root.add_child(game)
	game._set_language("zh_TW", false)
	await process_frame
	_check(game.music_on and game.music.playing and game.music.stream.loop, "music loops from the start")
	_check(game.menu_music.text == "音樂：開", "Chinese label shows on")
	game.menu_music.pressed.emit()
	_check(not game.music_on and not game.music.playing, "toggle stops music")
	_check(game.menu_music.text == "音樂：關", "Chinese label shows off")
	_check(not I18n.music_on(), "off persists")
	game._set_language("en", false)
	_check(game.menu_music.text == "Music: Off", "English label shows off")
	game.menu_music.pressed.emit()
	_check(game.music_on and game.menu_music.text == "Music: On" and I18n.music_on(), "toggle back on persists")
	I18n.save_music(false)
	var reopened = Main.instantiate()
	root.add_child(reopened)
	await process_frame
	_check(not reopened.music_on and not reopened.music.playing, "saved off is honoured on launch")
	var restore := FileAccess.open(I18n.SETTINGS, FileAccess.WRITE)
	restore.store_string(original)
	restore.close()
	print("music checks: %d failed" % errors)
	quit(errors)

func _check(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		push_error("FAIL: " + label)
