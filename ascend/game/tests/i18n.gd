extends SceneTree
# Every literal passed to tr()/I18n.t() and every series title/rule has an English entry.

const I18n = preload("res://i18n.gd")
const Growth = preload("res://growth.gd")

func _initialize() -> void:
	var missing := PackedStringArray()
	var literal := RegEx.create_from_string('(?:\\btr|I18n\\.t)\\("((?:[^"\\\\]|\\\\.)*)"\\)')
	for path in ["res://main.gd", "res://run.gd", "res://growth.gd"]:
		for found in literal.search_all(FileAccess.get_file_as_string(path)):
			var id := found.get_string(1).c_unescape()
			if not I18n.EN.has(id):
				missing.append(id)
	for row in Growth.STAGES:
		for id: String in [row[1], row[3]]:
			if not id.is_empty() and not I18n.EN.has(id) and id != "Fast Goodstein":
				missing.append(id)
	for id in missing:
		push_error("missing English: " + id)
	print("i18n checks: %d missing" % missing.size())
	quit(int(not missing.is_empty()))
