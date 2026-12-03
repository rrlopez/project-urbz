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

func test_valid_npc_has_no_errors() -> void:
	var index: Dictionary = {
		"locations": {"sari_sari_store": {"id": "sari_sari_store", "name_key": "loc.ok", "tags": [], "anchors": ["door"]}},
		"npcs": {"lola_pacing": {
			"id": "lola_pacing", "display_name": "Lola Pacing", "tier": "main", "faction": "residents",
			"home_location": "sari_sari_store",
			"schedules": {"weekday": [{"from": "05:30", "to": "24:00", "location": "sari_sari_store", "activity": "tend_store"}]},
		}},
	}
	var sources: Dictionary = {"npcs/lola_pacing": "res://fake/npcs/lola_pacing.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	assert_eq(errors.size(), 0, "errors: %s" % [errors])

func test_npc_id_not_matching_filename_reports_error() -> void:
	var index: Dictionary = {"npcs": {"lola_pacing": {"id": "lola_pacing", "display_name": "Lola", "tier": "main", "faction": "residents", "home_location": "x"}}}
	var sources: Dictionary = {"npcs/lola_pacing": "res://fake/npcs/wrong_name.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("does not match filename"):
			found = true
	assert_true(found, "expected a filename-mismatch error, got: %s" % [errors])

func test_npc_missing_required_field_reports_error() -> void:
	var index: Dictionary = {"npcs": {"bad_npc": {"id": "bad_npc", "display_name": "Bad"}}}
	var sources: Dictionary = {"npcs/bad_npc": "res://fake/npcs/bad_npc.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("home_location") and error.contains("missing required field"):
			found = true
	assert_true(found, "expected a missing 'home_location' error, got: %s" % [errors])

func test_npc_dangling_home_location_reports_error() -> void:
	var index: Dictionary = {"npcs": {"bad_npc": {
		"id": "bad_npc", "display_name": "Bad", "tier": "main", "faction": "residents", "home_location": "no_such_place",
	}}}
	var sources: Dictionary = {"npcs/bad_npc": "res://fake/npcs/bad_npc.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("dangling reference 'no_such_place'"):
			found = true
	assert_true(found, "expected a dangling home_location reference error, got: %s" % [errors])

func test_npc_unknown_day_type_reports_error() -> void:
	var index: Dictionary = {"npcs": {"bad_npc": {
		"id": "bad_npc", "display_name": "Bad", "tier": "main", "faction": "residents", "home_location": "x",
		"schedules": {"not_a_day_type": [{"from": "00:00", "to": "24:00", "location": "x", "activity": "sleep"}]},
	}}}
	var sources: Dictionary = {"npcs/bad_npc": "res://fake/npcs/bad_npc.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("'not_a_day_type' is not a known day type"):
			found = true
	assert_true(found, "expected an unknown day type error, got: %s" % [errors])

func test_npc_block_bad_time_format_reports_error() -> void:
	var index: Dictionary = {"npcs": {"bad_npc": {
		"id": "bad_npc", "display_name": "Bad", "tier": "main", "faction": "residents", "home_location": "x",
		"schedules": {"weekday": [{"from": "5:30am", "to": "24:00", "location": "x", "activity": "sleep"}]},
	}}}
	var sources: Dictionary = {"npcs/bad_npc": "res://fake/npcs/bad_npc.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("is not HH:MM"):
			found = true
	assert_true(found, "expected a bad time-format error, got: %s" % [errors])

func test_npc_override_duplicate_id_reports_error() -> void:
	var index: Dictionary = {"npcs": {"bad_npc": {
		"id": "bad_npc", "display_name": "Bad", "tier": "main", "faction": "residents", "home_location": "x",
		"schedule_overrides": [
			{"id": "dup", "priority": 1, "replace_day_type": "weekday", "blocks": [{"from": "00:00", "to": "24:00", "location": "x", "activity": "sleep"}]},
			{"id": "dup", "priority": 2, "replace_day_type": "weekend", "blocks": [{"from": "00:00", "to": "24:00", "location": "x", "activity": "sleep"}]},
		],
	}}}
	var sources: Dictionary = {"npcs/bad_npc": "res://fake/npcs/bad_npc.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("duplicate override id 'dup'"):
			found = true
	assert_true(found, "expected a duplicate override id error, got: %s" % [errors])

func test_npc_override_missing_priority_reports_error() -> void:
	var index: Dictionary = {"npcs": {"bad_npc": {
		"id": "bad_npc", "display_name": "Bad", "tier": "main", "faction": "residents", "home_location": "x",
		"schedule_overrides": [
			{"id": "o1", "replace_day_type": "weekday", "blocks": [{"from": "00:00", "to": "24:00", "location": "x", "activity": "sleep"}]},
		],
	}}}
	var sources: Dictionary = {"npcs/bad_npc": "res://fake/npcs/bad_npc.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("priority: missing or not an int"):
			found = true
	assert_true(found, "expected a missing priority error, got: %s" % [errors])

func test_npc_override_with_both_add_and_replace_reports_error() -> void:
	var index: Dictionary = {"npcs": {"bad_npc": {
		"id": "bad_npc", "display_name": "Bad", "tier": "main", "faction": "residents", "home_location": "x",
		"schedule_overrides": [
			{"id": "o1", "priority": 1,
				"replace_day_type": "weekday", "blocks": [{"from": "00:00", "to": "24:00", "location": "x", "activity": "sleep"}],
				"add_blocks": [{"day_type": "weekday", "from": "00:00", "to": "24:00", "location": "x", "activity": "sleep"}]},
		],
	}}}
	var sources: Dictionary = {"npcs/bad_npc": "res://fake/npcs/bad_npc.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("must have exactly one of add_blocks or"):
			found = true
	assert_true(found, "expected an add_blocks/replace_day_type exclusivity error, got: %s" % [errors])

func test_npc_override_neither_add_nor_replace_reports_error() -> void:
	var index: Dictionary = {"npcs": {"bad_npc": {
		"id": "bad_npc", "display_name": "Bad", "tier": "main", "faction": "residents", "home_location": "x",
		"schedule_overrides": [{"id": "o1", "priority": 1}],
	}}}
	var sources: Dictionary = {"npcs/bad_npc": "res://fake/npcs/bad_npc.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("must have exactly one of add_blocks or"):
			found = true
	assert_true(found, "expected an add_blocks/replace_day_type exclusivity error, got: %s" % [errors])

func test_npc_add_blocks_entry_missing_day_type_reports_error() -> void:
	var index: Dictionary = {"npcs": {"bad_npc": {
		"id": "bad_npc", "display_name": "Bad", "tier": "main", "faction": "residents", "home_location": "x",
		"schedule_overrides": [
			{"id": "o1", "priority": 1, "add_blocks": [{"from": "00:00", "to": "24:00", "location": "x", "activity": "sleep"}]},
		],
	}}}
	var sources: Dictionary = {"npcs/bad_npc": "res://fake/npcs/bad_npc.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("add_blocks: missing required field 'day_type'"):
			found = true
	assert_true(found, "expected an add_blocks missing day_type error, got: %s" % [errors])

func _dialogue_index_with_add_debt_payload(payload: Dictionary) -> Dictionary:
	return {
		"locations": {"x": {"id": "x", "name_key": "loc.ok", "tags": [], "anchors": ["door"]}},
		"npcs": {"lola_pacing": {"id": "lola_pacing", "display_name": "Lola", "tier": "main", "faction": "residents", "home_location": "x"}},
		"dialogue": {"bad_dialogue": {
			"id": "bad_dialogue", "speaker": "lola_pacing", "start": "menu",
			"nodes": {"menu": {"text_key": "item.ok", "choices": [
				{"text_key": "item.ok", "end": true, "effects": [{"add_debt": payload}]},
			]}},
		}},
	}

func test_add_debt_bad_direction_reports_error() -> void:
	var index: Dictionary = _dialogue_index_with_add_debt_payload({"direction": "not_a_direction", "npc": "lola_pacing", "size": "small"})
	var sources: Dictionary = {"dialogue/bad_dialogue": "res://fake/dialogue/bad_dialogue.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("direction") and error.contains("not_a_direction"):
			found = true
	assert_true(found, "expected a bad direction error, got: %s" % [errors])

func test_add_debt_bad_size_reports_error() -> void:
	var index: Dictionary = _dialogue_index_with_add_debt_payload({"direction": "owed_to_player", "npc": "lola_pacing", "size": "huge"})
	var sources: Dictionary = {"dialogue/bad_dialogue": "res://fake/dialogue/bad_dialogue.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("size") and error.contains("huge"):
			found = true
	assert_true(found, "expected a bad size error, got: %s" % [errors])

func test_add_debt_unknown_npc_reports_error() -> void:
	var index: Dictionary = _dialogue_index_with_add_debt_payload({"direction": "owed_to_player", "npc": "nobody", "size": "small"})
	var sources: Dictionary = {"dialogue/bad_dialogue": "res://fake/dialogue/bad_dialogue.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("dangling reference 'nobody'"):
			found = true
	assert_true(found, "expected a dangling npc reference error, got: %s" % [errors])

func test_add_debt_valid_payload_has_no_errors() -> void:
	var index: Dictionary = _dialogue_index_with_add_debt_payload({"direction": "owed_to_player", "npc": "lola_pacing", "size": "small"})
	var sources: Dictionary = {"dialogue/bad_dialogue": "res://fake/dialogue/bad_dialogue.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	assert_eq(errors.size(), 0, "errors: %s" % [errors])

func test_debt_sizes_missing_size_reports_error() -> void:
	var index: Dictionary = {"rules": {"debt_sizes": {"small": 1, "medium": 3}}}
	var sources: Dictionary = {"rules/debt_sizes": "res://fake/rules/debt_sizes.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("'large'") and error.contains("positive int"):
			found = true
	assert_true(found, "expected a missing 'large' debt size error, got: %s" % [errors])

func _index_with_traits_rules() -> Dictionary:
	return {
		"rules": {"traits": {
			"traits": [{"id": "trusting"}, {"id": "afraid"}],
			"effects": [{"trait": "afraid", "gte": 0.7, "modifiers": ["avoid_public_blocks"]}],
		}},
	}

func test_npc_bad_trait_id_reports_error() -> void:
	var index: Dictionary = _index_with_traits_rules()
	index["npcs"] = {"lola_pacing": {
		"id": "lola_pacing", "display_name": "Lola", "tier": "main", "faction": "residents", "home_location": "x",
		"traits": {"not_a_trait": 0.5},
	}}
	var sources: Dictionary = {"npcs/lola_pacing": "res://fake/npcs/lola_pacing.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("unknown trait 'not_a_trait'"):
			found = true
	assert_true(found, "expected an unknown trait error, got: %s" % [errors])

func test_npc_trait_value_out_of_range_reports_error() -> void:
	var index: Dictionary = _index_with_traits_rules()
	index["npcs"] = {"lola_pacing": {
		"id": "lola_pacing", "display_name": "Lola", "tier": "main", "faction": "residents", "home_location": "x",
		"traits": {"trusting": 1.5},
	}}
	var sources: Dictionary = {"npcs/lola_pacing": "res://fake/npcs/lola_pacing.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("traits.trusting") and error.contains("must be in"):
			found = true
	assert_true(found, "expected a trait value range error, got: %s" % [errors])

func test_dialogue_add_memory_unknown_tag_reports_error() -> void:
	var index: Dictionary = _index_with_traits_rules()
	index["locations"] = {"x": {"id": "x", "name_key": "loc.ok", "tags": [], "anchors": ["door"]}}
	index["npcs"] = {"lola_pacing": {
		"id": "lola_pacing", "display_name": "Lola", "tier": "main", "faction": "residents", "home_location": "x",
		"memory_tags": ["helped_store"],
	}}
	index["dialogue"] = {"bad_dialogue": {
		"id": "bad_dialogue", "speaker": "lola_pacing", "start": "menu",
		"nodes": {"menu": {"text_key": "item.ok", "choices": [
			{"text_key": "item.ok", "end": true, "effects": [{"add_memory": {"npc": "lola_pacing", "tag": "not_declared"}}]},
		]}},
	}}
	var sources: Dictionary = {"dialogue/bad_dialogue": "res://fake/dialogue/bad_dialogue.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("memory tag 'not_declared'"):
			found = true
	assert_true(found, "expected an undeclared memory tag error, got: %s" % [errors])

func test_dialogue_memory_condition_unknown_tag_reports_error() -> void:
	var index: Dictionary = _index_with_traits_rules()
	index["locations"] = {"x": {"id": "x", "name_key": "loc.ok", "tags": [], "anchors": ["door"]}}
	index["npcs"] = {"lola_pacing": {
		"id": "lola_pacing", "display_name": "Lola", "tier": "main", "faction": "residents", "home_location": "x",
		"memory_tags": ["helped_store"],
	}}
	index["dialogue"] = {"bad_dialogue": {
		"id": "bad_dialogue", "speaker": "lola_pacing", "start": "greeting",
		"nodes": {
			"greeting": {"variants": [
				{"when": {"memory": {"npc": "lola_pacing", "tag": "not_declared"}}, "text_key": "item.ok", "next": "menu"},
				{"when": {}, "text_key": "item.ok", "next": "menu"},
			]},
			"menu": {"text_key": "item.ok", "end": true},
		},
	}}
	var sources: Dictionary = {"dialogue/bad_dialogue": "res://fake/dialogue/bad_dialogue.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("memory tag 'not_declared'"):
			found = true
	assert_true(found, "expected an undeclared memory tag error, got: %s" % [errors])

func test_traits_rules_unknown_effect_trait_reports_error() -> void:
	var index: Dictionary = {"rules": {"traits": {
		"traits": [{"id": "trusting"}],
		"effects": [{"trait": "no_such_trait", "gte": 0.7, "modifiers": []}],
	}}}
	var sources: Dictionary = {"rules/traits": "res://fake/rules/traits.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("trait 'no_such_trait' not found in traits"):
			found = true
	assert_true(found, "expected an unknown effect trait error, got: %s" % [errors])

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
