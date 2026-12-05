extends GutTest
## Pure SaveLogic tests: no autoload/scene-tree dependency.

func test_slot_path_is_under_user_and_slot_specific() -> void:
	assert_eq(SaveLogic.slot_path(1), "user://save_slot_1.json")
	assert_eq(SaveLogic.slot_path(2), "user://save_slot_2.json")

func test_build_stamps_current_version() -> void:
	var result: Dictionary = SaveLogic.build({"flags": ["a"]})
	assert_eq(result.version, SaveLogic.CURRENT_VERSION)
	assert_eq(result.flags, ["a"])

func test_migrate_v1_dict_is_upgraded_to_current() -> void:
	# A v1 save is migrated to CURRENT_VERSION (now v2), not left at v1.
	var data: Dictionary = {"version": 1, "flags": ["met_lola"]}
	var result: Dictionary = SaveLogic.migrate(data)
	assert_eq(result.version, SaveLogic.CURRENT_VERSION)
	assert_eq(result.flags, ["met_lola"])

func test_migrate_v1_adds_v2_player_fields() -> void:
	var data: Dictionary = {"version": 1, "player": {"trust": 0, "influence": 0, "inventory": {}}}
	var result: Dictionary = SaveLogic.migrate(data)
	var player: Dictionary = result.get("player", {})
	assert_true(player.has("stats"))
	assert_true(player.has("skills"))
	assert_true(player.has("perks"))
	assert_true(player.has("titles"))
	assert_eq(int(player.get("growth_points")), 4)
	assert_true(player.has("check_log"))
	assert_true(player.has("claimed_gp_milestones"))
	assert_true(player.has("daily_action_counters"))
	assert_true(player.has("mentor_unlocked"))

func test_migrate_v2_dict_comes_back_unchanged() -> void:
	var data: Dictionary = {"version": 2, "flags": ["met_lola"]}
	var result: Dictionary = SaveLogic.migrate(data)
	assert_eq(result.version, 2)
	assert_eq(result.flags, ["met_lola"])

func test_migrate_missing_version_defaults_to_current() -> void:
	var data: Dictionary = {"flags": []}
	var result: Dictionary = SaveLogic.migrate(data)
	assert_eq(result.version, SaveLogic.CURRENT_VERSION)

func test_migrate_future_version_is_rejected() -> void:
	var data: Dictionary = {"version": SaveLogic.CURRENT_VERSION + 1}
	var result: Dictionary = SaveLogic.migrate(data)
	assert_true(result.is_empty())
