extends GutTest

const OBJECT_IDS: Array = ["fridge", "bed", "shower", "tv", "water_pump_poso"]

func test_all_five_placeholder_objects_parse_ok() -> void:
	for object_id in OBJECT_IDS:
		var result: Dictionary = ObjectLoader.load_object(object_id)
		assert_true(result.ok, "%s should parse ok, errors: %s" % [object_id, result.errors])

func test_missing_required_field_reports_error() -> void:
	var result: Dictionary = ObjectLoader.parse("{\"name_key\": \"obj.x\", \"actions\": []}")
	assert_false(result.ok)
	assert_true(result.errors.size() > 0)

func test_missing_action_label_key_reports_error() -> void:
	var json_text: String = "{\"id\": \"x\", \"name_key\": \"obj.x\", \"actions\": [ {\"id\": \"a\", \"duration_min\": 5} ]}"
	var result: Dictionary = ObjectLoader.parse(json_text)
	assert_false(result.ok)

func test_single_action_object_default_action_is_actions_zero() -> void:
	var result: Dictionary = ObjectLoader.load_object("fridge")
	var default_action: Dictionary = ObjectLoader.get_default_action(result.data)
	assert_eq(default_action.id, "eat")

func test_multi_action_object_has_more_than_one_action() -> void:
	var result: Dictionary = ObjectLoader.load_object("water_pump_poso")
	var actions: Array = result.data.actions
	assert_eq(actions.size(), 2)
	assert_eq(ObjectLoader.get_default_action(result.data).id, "fetch_water")

func test_get_text_returns_known_key() -> void:
	var text: String = ObjectLoader.get_text("obj.fridge")
	assert_eq(text, "Fridge")

func test_get_text_falls_back_to_key_when_missing() -> void:
	var text: String = ObjectLoader.get_text("obj.does_not_exist")
	assert_eq(text, "obj.does_not_exist")
