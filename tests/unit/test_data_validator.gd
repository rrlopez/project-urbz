extends GutTest

const TEXT_KEYS: Dictionary = {"item.ok": "OK", "loc.ok": "OK"}
const _VALID_LOCATION: Dictionary = {"id": "somewhere", "name_key": "loc.ok", "tags": [], "anchors": ["door"]}

func _valid_npc() -> Dictionary:
	return {"id": "jun_jun_pacheco", "display_name": "x", "tier": "supporting", "faction": "residents", "home_location": "somewhere"}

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

func _dialogue_index_with_node_speaker(speaker: Variant) -> Dictionary:
	return {
		"locations": {"x": {"id": "x", "name_key": "loc.ok", "tags": [], "anchors": ["door"]}},
		"npcs": {"lola_pacing": {"id": "lola_pacing", "display_name": "Lola", "tier": "main", "faction": "residents", "home_location": "x"}},
		"dialogue": {"bad_dialogue": {
			"id": "bad_dialogue", "speaker": "lola_pacing", "start": "arrival",
			"nodes": {"arrival": {"speaker": speaker, "text_key": "item.ok", "end": true}},
		}},
	}

func test_dialogue_node_speaker_narrator_has_no_errors() -> void:
	var index: Dictionary = _dialogue_index_with_node_speaker("narrator")
	var sources: Dictionary = {"dialogue/bad_dialogue": "res://fake/dialogue/bad_dialogue.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	assert_eq(errors.size(), 0, "errors: %s" % [errors])

func test_dialogue_node_speaker_unknown_npc_reports_error() -> void:
	var index: Dictionary = _dialogue_index_with_node_speaker("nobody")
	var sources: Dictionary = {"dialogue/bad_dialogue": "res://fake/dialogue/bad_dialogue.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("speaker") and error.contains("dangling reference 'nobody'"):
			found = true
	assert_true(found, "expected a dangling speaker reference error, got: %s" % [errors])

func test_dialogue_node_speaker_wrong_type_reports_error() -> void:
	var index: Dictionary = _dialogue_index_with_node_speaker(5)
	var sources: Dictionary = {"dialogue/bad_dialogue": "res://fake/dialogue/bad_dialogue.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("speaker") and error.contains("must be a String"):
			found = true
	assert_true(found, "expected a bad speaker type error, got: %s" % [errors])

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

func _valid_quest_node(node_id: String, route_type: String, requires: Variant) -> Dictionary:
	return {
		"id": node_id, "type": "quest_node", "route_type": route_type, "district": "tabing_ilog",
		"title_key": "item.ok", "requires": requires,
		"objectives": [{"id": "go", "type": "go_to", "location": "x"}],
		"delivers": {"clue": "c", "suspense": "s", "comedy": "j"},
		"on_complete": [{"add_clue": "c"}],
	}

func test_valid_quest_web_has_no_errors() -> void:
	var index: Dictionary = {
		"locations": {"x": {"id": "x", "name_key": "loc.ok", "tags": [], "anchors": ["door"]}},
		"quests": {
			"node_a": _valid_quest_node("node_a", "shortcut", {"flag": "met"}),
			"node_b": _valid_quest_node("node_b", "longcut", {}),
			"web_x": {
				"id": "web_x", "type": "web", "title_key": "item.ok", "goal": "g",
				"nodes": ["node_a", "node_b"], "min_nodes_to_clear": 1,
			},
		},
	}
	var sources: Dictionary = {"quests/node_a": "res://fake/node_a.json", "quests/node_b": "res://fake/node_b.json", "quests/web_x": "res://fake/web_x.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	assert_eq(errors.size(), 0, "errors: %s" % [errors])

func test_quest_entry_bad_type_reports_error() -> void:
	var index: Dictionary = {"quests": {"bad": {"id": "bad", "type": "not_a_real_type"}}}
	var sources: Dictionary = {"quests/bad": "res://fake/bad.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("is not 'web', 'quest_node' or 'side_quest'"):
			found = true
	assert_true(found, "expected a bad quest type error, got: %s" % [errors])

func test_quest_node_unknown_objective_type_reports_error() -> void:
	var index: Dictionary = {"quests": {"node_a": {
		"id": "node_a", "type": "quest_node", "route_type": "shortcut", "district": "tabing_ilog", "title_key": "item.ok",
		"objectives": [{"id": "bad_obj", "type": "not_a_real_objective_type"}],
		"delivers": {"clue": "c", "suspense": "s", "comedy": "j"}, "on_complete": [],
	}}}
	var sources: Dictionary = {"quests/node_a": "res://fake/node_a.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("unknown objective type 'not_a_real_objective_type'"):
			found = true
	assert_true(found, "expected an unknown objective type error, got: %s" % [errors])

func test_quest_node_missing_delivers_key_reports_error() -> void:
	var index: Dictionary = {"locations": {"x": {"id": "x", "name_key": "loc.ok", "tags": [], "anchors": ["door"]}},
		"quests": {"node_a": {
			"id": "node_a", "type": "quest_node", "route_type": "shortcut", "district": "tabing_ilog", "title_key": "item.ok",
			"objectives": [{"id": "go", "type": "go_to", "location": "x"}],
			"delivers": {"clue": "c", "suspense": ""}, "on_complete": [],
		}},
	}
	var sources: Dictionary = {"quests/node_a": "res://fake/node_a.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("delivers.comedy") and error.contains("missing required field"):
			found = true
	assert_true(found, "expected a missing delivers.comedy error, got: %s" % [errors])

func test_quest_node_go_to_dangling_location_reports_error() -> void:
	var index: Dictionary = {"quests": {"node_a": {
		"id": "node_a", "type": "quest_node", "route_type": "shortcut", "district": "tabing_ilog", "title_key": "item.ok",
		"objectives": [{"id": "go", "type": "go_to", "location": "no_such_place"}],
		"delivers": {"clue": "c", "suspense": "s", "comedy": "j"}, "on_complete": [],
	}}}
	var sources: Dictionary = {"quests/node_a": "res://fake/node_a.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("dangling reference 'no_such_place'"):
			found = true
	assert_true(found, "expected a dangling location reference error, got: %s" % [errors])

func test_quest_node_requires_check_missing_fail_forward_reports_error() -> void:
	var index: Dictionary = {"locations": {"x": {"id": "x", "name_key": "loc.ok", "tags": [], "anchors": ["door"]}},
		"quests": {"node_a": {
			"id": "node_a", "type": "quest_node", "route_type": "shortcut", "district": "tabing_ilog", "title_key": "item.ok",
			"requires": {"check": {"id": "c1", "difficulty": 0}},
			"objectives": [{"id": "go", "type": "go_to", "location": "x"}],
			"delivers": {"clue": "c", "suspense": "s", "comedy": "j"}, "on_complete": [],
		}},
	}
	var sources: Dictionary = {"quests/node_a": "res://fake/node_a.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("fail_forward"):
			found = true
	assert_true(found, "expected a missing fail_forward error, got: %s" % [errors])

func test_web_dangling_node_reports_error() -> void:
	var index: Dictionary = {"quests": {"web_x": {
		"id": "web_x", "type": "web", "title_key": "item.ok", "goal": "g",
		"nodes": ["no_such_node"], "min_nodes_to_clear": 1,
	}}}
	var sources: Dictionary = {"quests/web_x": "res://fake/web_x.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("'no_such_node' not found as a quest_node"):
			found = true
	assert_true(found, "expected a dangling web node error, got: %s" % [errors])

func _valid_side_quest() -> Dictionary:
	return {
		"id": "sq_a", "type": "side_quest", "giver": "jun_jun_pacheco", "title_key": "item.ok",
		"setup_key": "item.ok", "comedy_beat_key": "item.ok",
		"reveal": {"id": "rev_a", "clue_text_key": "item.ok"},
		"solutions": [{"id": "sol_a", "label_key": "item.ok", "effects": []}],
	}

func test_valid_side_quest_has_no_errors() -> void:
	var index: Dictionary = {"locations": {"somewhere": _VALID_LOCATION}, "npcs": {"jun_jun_pacheco": _valid_npc()}, "quests": {"sq_a": _valid_side_quest()}}
	var sources: Dictionary = {"quests/sq_a": "res://fake/sq_a.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	assert_eq(errors.size(), 0, "errors: %s" % [errors])

func test_side_quest_missing_giver_reports_error() -> void:
	var data: Dictionary = _valid_side_quest()
	data.erase("giver")
	var index: Dictionary = {"quests": {"sq_a": data}}
	var sources: Dictionary = {"quests/sq_a": "res://fake/sq_a.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("giver") and error.contains("missing required field"):
			found = true
	assert_true(found, "expected a missing giver error, got: %s" % [errors])

func test_side_quest_dangling_giver_reports_error() -> void:
	var index: Dictionary = {"quests": {"sq_a": _valid_side_quest()}}
	var sources: Dictionary = {"quests/sq_a": "res://fake/sq_a.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("giver") and error.contains("dangling reference 'jun_jun_pacheco'"):
			found = true
	assert_true(found, "expected a dangling giver error, got: %s" % [errors])

func test_side_quest_duplicate_solution_id_reports_error() -> void:
	var data: Dictionary = _valid_side_quest()
	data["solutions"] = [{"id": "sol_a", "label_key": "item.ok", "effects": []}, {"id": "sol_a", "label_key": "item.ok", "effects": []}]
	var index: Dictionary = {"locations": {"somewhere": _VALID_LOCATION}, "npcs": {"jun_jun_pacheco": _valid_npc()}, "quests": {"sq_a": data}}
	var sources: Dictionary = {"quests/sq_a": "res://fake/sq_a.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("duplicate solution id 'sol_a'"):
			found = true
	assert_true(found, "expected a duplicate solution id error, got: %s" % [errors])

func test_side_quest_add_schedule_override_unknown_override_id_reports_error() -> void:
	var data: Dictionary = _valid_side_quest()
	data["solutions"] = [{"id": "sol_a", "label_key": "item.ok", "effects": [{"add_schedule_override": {"npc": "tonyo_bully", "override_id": "no_such_override"}}]}]
	var tonyo: Dictionary = _valid_npc()
	tonyo["schedule_overrides"] = [{"id": "plays_at_court", "priority": 1, "add_blocks": []}]
	var index: Dictionary = {
		"locations": {"somewhere": _VALID_LOCATION},
		"npcs": {"jun_jun_pacheco": _valid_npc(), "tonyo_bully": tonyo},
		"quests": {"sq_a": data},
	}
	var sources: Dictionary = {"quests/sq_a": "res://fake/sq_a.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("override_id") and error.contains("no_such_override"):
			found = true
	assert_true(found, "expected an unknown override_id error, got: %s" % [errors])

func test_side_quest_requires_check_missing_fail_forward_reports_error() -> void:
	var data: Dictionary = _valid_side_quest()
	data["solutions"] = [{"id": "sol_a", "label_key": "item.ok", "effects": [], "requires": {"check": {"id": "c1", "difficulty": 0}}}]
	var index: Dictionary = {"locations": {"somewhere": _VALID_LOCATION}, "npcs": {"jun_jun_pacheco": _valid_npc()}, "quests": {"sq_a": data}}
	var sources: Dictionary = {"quests/sq_a": "res://fake/sq_a.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("missing required field 'fail_forward'"):
			found = true
	assert_true(found, "expected a missing fail_forward error, got: %s" % [errors])

func test_valid_rumor_has_no_errors() -> void:
	var index: Dictionary = {"rumors": {"rumor_x": {
		"id": "rumor_x", "text_key": "item.ok", "spread_rate": 0.3,
		"channels": {"gossip": 1.0, "radio": 2.0}, "effects_when_believed": [{"set_flag": "x"}],
		"can_be_corrected_by": ["correction_a"],
	}}}
	var sources: Dictionary = {"rumors/rumor_x": "res://fake/rumor_x.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	assert_eq(errors.size(), 0, "errors: %s" % [errors])

func test_rumor_unknown_channel_key_reports_error() -> void:
	var index: Dictionary = {"rumors": {"rumor_x": {
		"id": "rumor_x", "text_key": "item.ok", "spread_rate": 0.3,
		"channels": {"carrier_pigeon": 1.0}, "effects_when_believed": [],
	}}}
	var sources: Dictionary = {"rumors/rumor_x": "res://fake/rumor_x.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("carrier_pigeon"):
			found = true
	assert_true(found, "expected an unknown channel key error, got: %s" % [errors])

func test_rumor_missing_spread_rate_reports_error() -> void:
	var index: Dictionary = {"rumors": {"rumor_x": {
		"id": "rumor_x", "text_key": "item.ok",
		"channels": {"gossip": 1.0}, "effects_when_believed": [],
	}}}
	var sources: Dictionary = {"rumors/rumor_x": "res://fake/rumor_x.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("spread_rate"):
			found = true
	assert_true(found, "expected a missing spread_rate error, got: %s" % [errors])

func test_npc_discovery_locations_dangling_reports_error() -> void:
	var index: Dictionary = {"npcs": {"ben": {
		"id": "ben", "display_name": "Ben", "tier": "minor", "faction": "residents", "home_location": "x",
		"discovery": {"locations": ["no_such_place"], "appear_when": {}},
	}}, "locations": {"x": {"id": "x", "name_key": "loc.ok", "tags": [], "anchors": ["door"]}}}
	var sources: Dictionary = {"npcs/ben": "res://fake/ben.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("discovery.locations") and error.contains("no_such_place"):
			found = true
	assert_true(found, "expected a dangling discovery location error, got: %s" % [errors])

func test_npc_unlock_on_favor_dangling_quest_reports_error() -> void:
	var index: Dictionary = {"npcs": {"ben": {
		"id": "ben", "display_name": "Ben", "tier": "minor", "faction": "residents", "home_location": "x",
		"unlock_on_favor": {"quest": "no_such_quest", "reward": []},
	}}, "locations": {"x": {"id": "x", "name_key": "loc.ok", "tags": [], "anchors": ["door"]}}}
	var sources: Dictionary = {"npcs/ben": "res://fake/ben.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("unlock_on_favor.quest") and error.contains("no_such_quest"):
			found = true
	assert_true(found, "expected a dangling unlock_on_favor.quest error, got: %s" % [errors])

func test_npc_services_stop_dangling_reports_error() -> void:
	var index: Dictionary = {"npcs": {"ben": {
		"id": "ben", "display_name": "Ben", "tier": "minor", "faction": "residents", "home_location": "x",
		"services": [{"id": "jeepney_fast_travel", "cost": 0, "stops": ["no_such_stop"]}],
	}}, "locations": {"x": {"id": "x", "name_key": "loc.ok", "tags": [], "anchors": ["door"]}}}
	var sources: Dictionary = {"npcs/ben": "res://fake/ben.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("services") and error.contains("no_such_stop"):
			found = true
	assert_true(found, "expected a dangling services stop error, got: %s" % [errors])

func _valid_event() -> Dictionary:
	return {
		"id": "ev_a", "type": "scripted_event", "location": "somewhere", "time": "19:00",
		"participants": ["jun_jun_pacheco"],
		"outcomes": [
			{"id": "a", "when": {"trust_gte": 20}, "effects": []},
			{"id": "b", "when": {}, "effects": []},
		],
	}

func test_valid_event_has_no_errors() -> void:
	var index: Dictionary = {"locations": {"somewhere": _VALID_LOCATION}, "npcs": {"jun_jun_pacheco": _valid_npc()}, "events": {"ev_a": _valid_event()}}
	var sources: Dictionary = {"events/ev_a": "res://fake/ev_a.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	assert_eq(errors.size(), 0, "errors: %s" % [errors])

func test_event_dangling_location_reports_error() -> void:
	var data: Dictionary = _valid_event()
	data["location"] = "no_such_place"
	var index: Dictionary = {"npcs": {"jun_jun_pacheco": _valid_npc()}, "events": {"ev_a": data}}
	var sources: Dictionary = {"events/ev_a": "res://fake/ev_a.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("dangling reference 'no_such_place'"):
			found = true
	assert_true(found, "expected a dangling location error, got: %s" % [errors])

func test_event_bad_time_format_reports_error() -> void:
	var data: Dictionary = _valid_event()
	data["time"] = "7pm"
	var index: Dictionary = {"locations": {"somewhere": _VALID_LOCATION}, "npcs": {"jun_jun_pacheco": _valid_npc()}, "events": {"ev_a": data}}
	var sources: Dictionary = {"events/ev_a": "res://fake/ev_a.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("is not HH:MM"):
			found = true
	assert_true(found, "expected a bad time-format error, got: %s" % [errors])

func test_event_last_outcome_when_not_empty_reports_error() -> void:
	var data: Dictionary = _valid_event()
	data["outcomes"] = [{"id": "a", "when": {"trust_gte": 20}, "effects": []}]
	var index: Dictionary = {"locations": {"somewhere": _VALID_LOCATION}, "npcs": {"jun_jun_pacheco": _valid_npc()}, "events": {"ev_a": data}}
	var sources: Dictionary = {"events/ev_a": "res://fake/ev_a.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("catch-all default"):
			found = true
	assert_true(found, "expected a last-outcome-when error, got: %s" % [errors])

func test_event_dangling_participant_reports_error() -> void:
	var data: Dictionary = _valid_event()
	data["participants"] = ["no_such_npc"]
	var index: Dictionary = {"locations": {"somewhere": _VALID_LOCATION}, "events": {"ev_a": data}}
	var sources: Dictionary = {"events/ev_a": "res://fake/ev_a.json"}
	var errors: PackedStringArray = DataValidator.validate(index, sources, TEXT_KEYS)
	var found: bool = false
	for error in errors:
		if error.contains("dangling reference 'no_such_npc'"):
			found = true
	assert_true(found, "expected a dangling participant error, got: %s" % [errors])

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
