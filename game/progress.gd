class_name Progress
## Which levels are finished, saved to disk at once. The farm grows from this.

const SAVE := "user://progress.cfg"

static var finished: Array[String] = []

static var _path := ""


static func _static_init() -> void:
	open(SAVE)


## An empty path keeps everything in memory, for tests. Anything unreadable is ignored.
static func open(path: String) -> void:
	_path = path
	finished.clear()
	var file := ConfigFile.new()
	if not path or file.load(path) != OK:
		return
	var saved: Variant = file.get_value("progress", "finished", [])
	if saved is Array:
		for level: Variant in saved:
			if level is String and ResourceLoader.exists(level) and level not in finished:
				finished.append(level)


static func finish(level: String) -> void:
	if not level or level in finished:
		return
	finished.append(level)
	if not _path:
		return
	var file := ConfigFile.new()
	file.set_value("progress", "finished", finished)
	var error := file.save(_path)
	if error != OK:
		push_error("Could not save progress: %s" % error_string(error))
