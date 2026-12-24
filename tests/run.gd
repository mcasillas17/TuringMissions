extends SceneTree
## Runs every test_* method in tests/test_*.gd. Use tests/run.sh, not this directly.

const TICKS_PER_SECOND := 60

var _failures := 0
var _current := ""
var _added: Array[Node] = []


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		print("  FAIL %s: %s" % [_current, message])


## Adds a node to the tree and frees it when the current test ends.
func add(node: Node) -> Node:
	root.add_child(node)
	_added.append(node)
	return node


func seconds(s: float) -> void:
	for i in roundi(s * TICKS_PER_SECOND):
		await physics_frame


func _run() -> void:
	Progress.open("")  # never touch the real save
	var args := OS.get_cmdline_user_args()
	var filter := args[0] if args.size() > 0 else ""
	var count := 0
	for file in DirAccess.get_files_at("res://tests"):
		if not (file.begins_with("test_") and file.ends_with(".gd") and (filter == "" or file.contains(filter))):
			continue
		var script: GDScript = load("res://tests/" + file)
		if script == null or not script.can_instantiate():
			_failures += 1
			print("  FAIL %s does not compile" % file)
			continue
		for method in script.get_script_method_list():
			if not method.name.begins_with("test_"):
				continue
			_current = "%s/%s" % [file.get_basename(), method.name]
			print(_current)
			var suite: RefCounted = script.new()
			await suite.call(method.name, self)
			await _clean_up()
			count += 1
	if count == 0:
		_failures += 1
		print("  FAIL no tests matched")
	if _failures == 0:
		print("ALL PASSED (%d tests)" % count)
	else:
		print("%d CHECKS FAILED" % _failures)
	quit(0 if _failures == 0 else 1)


func _clean_up() -> void:
	paused = false
	Progress.open("")
	for action in InputMap.get_actions():
		Input.action_release(action)
	for node in _added:
		if is_instance_valid(node):
			node.queue_free()
	_added.clear()
	if current_scene:
		current_scene.queue_free()
	await physics_frame
	await physics_frame
