extends GutTest

var _registry: Node

func before_each() -> void:
	_registry = get_node("/root/DataRegistry")
	_registry.load_all()

## Restores the real /data content after fixture-pointed load_all() calls below,
## so later test files (e.g. LocationService tests) see the real registry.
func after_each() -> void:
	_registry.load_all()

func test_valid_data_loads_with_no_errors() -> void:
	assert_eq(_registry.get_errors().size(), 0, "errors: %s" % [_registry.get_errors()])

func test_finds_item_pandesal_bag() -> void:
	assert_true(_registry.has_entry("items", "pandesal_bag"))
	var data: Dictionary = _registry.get_entry("items", "pandesal_bag")
	assert_eq(data.name_key, "item.pandesal_bag")

func test_finds_location_sari_sari_store() -> void:
	assert_true(_registry.has_entry("locations", "sari_sari_store"))
	var data: Dictionary = _registry.get_entry("locations", "sari_sari_store")
	assert_eq(data.name_key, "loc.sari_sari_store")

func test_get_ids_returns_known_item_ids() -> void:
	var ids: PackedStringArray = _registry.get_ids("items")
	assert_true(ids.has("pandesal_bag"))
	assert_true(ids.has("stamped_clearance"))

func test_get_entry_missing_returns_empty_dictionary() -> void:
	assert_eq(_registry.get_entry("items", "does_not_exist"), {})
	assert_false(_registry.has_entry("items", "does_not_exist"))

func test_broken_fixture_reports_file_and_field() -> void:
	_registry.load_all("res://tests/fixtures/data_broken")
	var errors: PackedStringArray = _registry.get_errors()
	var found: bool = false
	for error in errors:
		assert_push_error(error)
		if error.contains("broken_item.json") and error.contains("type"):
			found = true
	assert_true(found, "expected an error mentioning broken_item.json and field 'type', got: %s" % [errors])

func test_duplicate_id_across_two_files_reports_error() -> void:
	_registry.load_all("res://tests/fixtures/data_dup")
	var errors: PackedStringArray = _registry.get_errors()
	var found: bool = false
	for error in errors:
		if error.contains("duplicate id 'dup_item'"):
			found = true
		assert_push_error(error)
	assert_true(found, "expected a duplicate id error, got: %s" % [errors])

func test_dangling_need_ref_reports_error() -> void:
	_registry.load_all("res://tests/fixtures/data_dangling")
	var errors: PackedStringArray = _registry.get_errors()
	var found: bool = false
	for error in errors:
		if error.contains("dangling reference 'nonexistent_need'"):
			found = true
		assert_push_error(error)
	assert_true(found, "expected a dangling need reference error, got: %s" % [errors])

func test_parse_error_reports_line_and_message() -> void:
	_registry.load_all("res://tests/fixtures/data_parse_error")
	var errors: PackedStringArray = _registry.get_errors()
	var found: bool = false
	for error in errors:
		if error.contains("unparseable.json") and error.contains("line"):
			found = true
		assert_push_error(error)
	assert_true(found, "expected a parse error mentioning the file and a line number, got: %s" % [errors])
