extends GutTest
## Tests the v1→v2 save migration using the fixture at
## tests/fixtures/saves/save_v1.json.

func test_v1_fixture_migrates_to_v2() -> void:
	var path: String = "res://tests/fixtures/saves/save_v1.json"
	assert_true(FileAccess.file_exists(path), "save_v1.json fixture must exist")
	var text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	assert_true(parsed is Dictionary, "fixture must be a valid JSON object")
	var data: Dictionary = SaveLogic.migrate(parsed as Dictionary)
	assert_false(data.is_empty(), "migration must not return empty")
	assert_eq(int(data.get("version")), SaveLogic.CURRENT_VERSION)

func test_v1_migration_adds_all_v2_player_fields() -> void:
	var path: String = "res://tests/fixtures/saves/save_v1.json"
	var text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	var data: Dictionary = SaveLogic.migrate(parsed as Dictionary)
	var player: Dictionary = data.get("player", {})
	# stats: all 6 at baseline 2
	var stats: Dictionary = player.get("stats", {})
	assert_eq(stats.get("sipag"), 2)
	assert_eq(stats.get("diskarte"), 2)
	assert_eq(stats.get("pakikisama"), 2)
	assert_eq(stats.get("talino"), 2)
	assert_eq(stats.get("tapang"), 2)
	assert_eq(stats.get("tibay"), 2)
	# skills/perks/titles empty; growth_points = 4
	assert_eq(player.get("skills"), {})
	assert_eq(player.get("perks"), [])
	assert_eq(player.get("titles"), [])
	assert_eq(int(player.get("growth_points")), 4)
	assert_eq(player.get("check_log"), [])
	assert_eq(player.get("claimed_gp_milestones"), {})
	assert_eq(player.get("daily_action_counters"), {})
	assert_eq(player.get("mentor_unlocked"), {})

func test_v1_migration_preserves_existing_fields() -> void:
	var path: String = "res://tests/fixtures/saves/save_v1.json"
	var text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	var data: Dictionary = SaveLogic.migrate(parsed as Dictionary)
	# Clock and other top-level fields survive migration.
	assert_true(data.has("clock"))
	assert_true(data.has("flags"))
