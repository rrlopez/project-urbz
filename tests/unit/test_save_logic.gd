extends GutTest
## Pure SaveLogic tests: no autoload/scene-tree dependency.

func test_slot_path_is_under_user_and_slot_specific() -> void:
	assert_eq(SaveLogic.slot_path(1), "user://save_slot_1.json")
	assert_eq(SaveLogic.slot_path(2), "user://save_slot_2.json")

func test_build_stamps_current_version() -> void:
	var result: Dictionary = SaveLogic.build({"flags": ["a"]})
	assert_eq(result.version, SaveLogic.CURRENT_VERSION)
	assert_eq(result.flags, ["a"])

func test_migrate_v1_dict_comes_back_unchanged() -> void:
	var data: Dictionary = {"version": 1, "flags": ["met_lola"]}
	var result: Dictionary = SaveLogic.migrate(data)
	assert_eq(result.version, 1)
	assert_eq(result.flags, ["met_lola"])

func test_migrate_missing_version_defaults_to_current() -> void:
	var data: Dictionary = {"flags": []}
	var result: Dictionary = SaveLogic.migrate(data)
	assert_eq(result.version, SaveLogic.CURRENT_VERSION)

func test_migrate_future_version_is_rejected() -> void:
	var data: Dictionary = {"version": SaveLogic.CURRENT_VERSION + 1}
	var result: Dictionary = SaveLogic.migrate(data)
	assert_true(result.is_empty())
