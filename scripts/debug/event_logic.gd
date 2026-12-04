class_name EventLogRingBuffer
extends RefCounted
## Pure ring-buffer helpers for EventLog (scripts/debug/event_log.gd): no
## autoload/scene-tree access, safe to unit test directly.

## Max entries EventLog keeps (Step 20 plan: "ring buffer of last 50 EventBus
## emissions").
const MAX_ENTRIES: int = 50

## Returns a new buffer with entry appended, trimming the oldest entries from
## the front so the result never exceeds max_size. Does not mutate buffer.
static func append(buffer: Array, entry: Dictionary, max_size: int = MAX_ENTRIES) -> Array:
	var result: Array = buffer.duplicate()
	result.append(entry)
	while result.size() > max_size:
		result.pop_front()
	return result
