# Headless test runner for Scrap Saint.
#
# Verification commands:
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --import
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tests/test_runner.gd
#
# The --import run is a one-time bootstrap so the global class_name cache
# resolves AppRoot and TestCase before scripted runs.

extends SceneTree

const TEST_ROOT: String = "res://tests"
const RUNNER_FILE: String = "test_runner.gd"
const CASE_FILE: String = "test_case.gd"


func _initialize() -> void:
	var suite_paths: PackedStringArray = _discover_suites(TEST_ROOT)
	var total_failures: int = 0
	var passed_suites: int = 0

	for suite_path: String in suite_paths:
		var test_case: TestCase = TestCase.new()
		_run_suite(suite_path, test_case)
		var suite_failures: int = test_case.failures.size()
		total_failures += suite_failures

		if suite_failures == 0:
			passed_suites += 1
			print("PASS: %s" % suite_path)
		else:
			print("FAIL: %s (%d failure(s))" % [suite_path, suite_failures])
			for failure: String in test_case.failures:
				print("  - %s" % failure)

	var suite_count: int = suite_paths.size()
	print("=== %d suite(s), %d passed, %d failure(s) ===" % [suite_count, passed_suites, total_failures])

	if total_failures == 0:
		quit(0)
	else:
		quit(1)


func _discover_suites(directory: String) -> PackedStringArray:
	var results: PackedStringArray = PackedStringArray()
	var dir: DirAccess = DirAccess.open(directory)
	if dir == null:
		push_error("Could not open test directory: %s" % directory)
		return results

	dir.list_dir_begin()
	var entry_name: String = dir.get_next()
	while entry_name != "":
		var full_path: String = directory.path_join(entry_name)
		if dir.current_is_dir() and entry_name != "." and entry_name != "..":
			results.append_array(_discover_suites(full_path))
		elif entry_name.begins_with("test_") and entry_name.ends_with(".gd") and entry_name != RUNNER_FILE and entry_name != CASE_FILE:
			results.append(full_path)
		entry_name = dir.get_next()
	dir.list_dir_end()

	return results


func _run_suite(suite_path: String, test_case: TestCase) -> void:
	var suite_script: GDScript = load(suite_path) as GDScript
	if suite_script == null:
		test_case.check(false, "Failed to load suite script: %s" % suite_path)
		return

	if not suite_script.has_method("run"):
		test_case.check(false, "Suite %s is missing static run(t: TestCase)" % suite_path)
		return

	suite_script.call("run", test_case)
