extends GutTest
## Covers EventLogRingBuffer (pure) and the EventLogAutoload singleton (Step 20 plan).

func test_append_trims_to_max_size() -> void:
	var buffer: Array = []
	for i in range(5):
		buffer = EventLogRingBuffer.append(buffer, {"n": i}, 3)
	assert_eq(buffer.size(), 3)
	assert_eq(buffer[0]["n"], 2)
	assert_eq(buffer[2]["n"], 4)

func test_append_keeps_order() -> void:
	var buffer: Array = []
	buffer = EventLogRingBuffer.append(buffer, {"n": 1}, 50)
	buffer = EventLogRingBuffer.append(buffer, {"n": 2}, 50)
	assert_eq(buffer[0]["n"], 1)
	assert_eq(buffer[1]["n"], 2)

func test_append_does_not_mutate_input() -> void:
	var buffer: Array = [{"n": 1}]
	var result: Array = EventLogRingBuffer.append(buffer, {"n": 2}, 50)
	assert_eq(buffer.size(), 1)
	assert_eq(result.size(), 2)

func test_autoload_records_event_bus_emissions() -> void:
	var log: Node = get_node("/root/EventLog")
	get_node("/root/EventBus").flag_set.emit("verify_event_log_flag", true)
	var entries: Array = log.get_entries()
	var found: bool = false
	for entry_variant in entries:
		var entry: Dictionary = entry_variant
		if String(entry.get("signal", "")) == "flag_set":
			found = true
	assert_true(found)

func test_autoload_caps_at_fifty_entries() -> void:
	var log: Node = get_node("/root/EventLog")
	var event_bus: Node = get_node("/root/EventBus")
	for i in range(60):
		event_bus.flag_set.emit("cap_test_%d" % i, true)
	assert_eq(log.get_entries().size(), 50)
