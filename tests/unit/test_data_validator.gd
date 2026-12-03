extends GutTest

const TEXT_KEYS: Dictionary = {"item.ok": "OK", "loc.ok": "OK"}

func test_valid_item_has_no_errors() -> void:
	var index: Dictionary = {
		"items": {"pandesal_bag": {"id": "pandesal_bag", "name_key": "item.ok", "type": "food", "stackable": true, "value_pesos": 20}},
	}
	var sources: Dictionary = {"items/pandesal_bag": "res://data/items/pandesal_bag.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	assert_eq(errors.size(), 0, "errors: %s" % [errors])

func test_item_missing_required_field_reports_error() -> void:
	var index: Dictionary = {
		"items": {"bad_item": {"id": "bad_item", "name_key": "item.ok", "stackable": true, "value_pesos": 20}},
	}
	var sources: Dictionary = {"items/bad_item": "res://fake/bad_item.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("bad_item.json") and error.contains("type"):
			found = true
	assert_true(found, "expected a missing 'type' error, got: %s" % [errors])

func test_item_wrong_type_field_reports_error() -> void:
	var index: Dictionary = {
		"items": {"bad_item": {"id": "bad_item", "name_key": "item.ok", "type": "food", "stackable": "not_a_bool", "value_pesos": 20}},
	}
	var sources: Dictionary = {"items/bad_item": "res://fake/bad_item.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("stackable"):
			found = true
	assert_true(found, "expected a bad 'stackable' type error, got: %s" % [errors])

func test_item_dangling_need_ref_reports_error() -> void:
	var index: Dictionary = {
		"items": {"bad_item": {"id": "bad_item", "name_key": "item.ok", "type": "food", "stackable": true, "value_pesos": 20,
			"effects_on_use": [{"need_delta": {"need": "no_such_need", "amount": 5}}]}},
		"needs": {"hunger": {"id": "hunger"}},
	}
	var sources: Dictionary = {"items/bad_item": "res://fake/bad_item.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("dangling reference 'no_such_need'"):
			found = true
	assert_true(found, "expected a dangling need reference error, got: %s" % [errors])

func test_location_dangling_name_key_reports_error() -> void:
	var index: Dictionary = {
		"locations": {"poso": {"id": "poso", "name_key": "loc.missing", "tags": [], "anchors": []}},
	}
	var sources: Dictionary = {"locations/poso": "res://fake/district.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("dangling reference 'loc.missing'"):
			found = true
	assert_true(found, "expected a dangling name_key reference error, got: %s" % [errors])

func test_location_missing_anchors_reports_error() -> void:
	var index: Dictionary = {
		"locations": {"poso": {"id": "poso", "name_key": "loc.ok", "tags": [], "anchors": []}},
	}
	var sources: Dictionary = {"locations/poso": "res://fake/district.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("anchors") and error.contains("non-empty"):
			found = true
	assert_true(found, "expected a non-empty anchors error, got: %s" % [errors])

func test_location_duplicate_anchor_reports_error() -> void:
	var index: Dictionary = {
		"locations": {"poso": {"id": "poso", "name_key": "loc.ok", "tags": [], "anchors": ["pump", "pump"]}},
	}
	var sources: Dictionary = {"locations/poso": "res://fake/district.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("duplicate anchor 'pump'"):
			found = true
	assert_true(found, "expected a duplicate anchor error, got: %s" % [errors])

func test_location_non_snake_case_anchor_reports_error() -> void:
	var index: Dictionary = {
		"locations": {"poso": {"id": "poso", "name_key": "loc.ok", "tags": [], "anchors": ["Not Snake"]}},
	}
	var sources: Dictionary = {"locations/poso": "res://fake/district.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("not a snake_case string"):
			found = true
	assert_true(found, "expected a snake_case anchor error, got: %s" % [errors])

func test_district_wrapper_entry_is_skipped() -> void:
	var index: Dictionary = {
		"locations": {
			"some_district": {"district": "some_district", "locations": [{"id": "poso", "name_key": "loc.ok", "tags": [], "anchors": ["pump"]}]},
			"poso": {"id": "poso", "name_key": "loc.ok", "tags": [], "anchors": ["pump"]},
		},
	}
	var sources: Dictionary = {"locations/some_district": "res://fake/district.json", "locations/poso": "res://fake/district.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	assert_eq(errors.size(), 0, "errors: %s" % [errors])
