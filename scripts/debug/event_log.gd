class_name EventLogAutoload
extends Node
## Autoload (registered after SaveManager in project.godot [autoload]). Keeps
## a ring buffer of the last 50 EventBus signal emissions (EventLogRingBuffer),
## for F8's bug report (bug_report.gd). Connects generically to every
## EventBus signal via get_signal_list(), using a per-arity (0-4 args)
## handler bound with the signal's own name, since a fixed-arity Callable
## connected to a signal of a different arity errors at runtime
## (docs/reference/godot-api-notes.md 2026-12-04). Every signal's emitted
## values are stringified immediately so stored entries never hold live Node
## references.

var _entries: Array = []

func _ready() -> void:
	var event_bus: Node = get_node("/root/EventBus")
	for signal_info_variant in event_bus.get_signal_list():
		var signal_info: Dictionary = signal_info_variant
		var signal_name: String = String(signal_info.get("name", ""))
		var arity: int = (signal_info.get("args", []) as Array).size()
		var handler: Callable = _handler_for_arity(arity)
		if not handler.is_valid():
			continue
		event_bus.connect(signal_name, handler.bind(signal_name))

## Returns the per-arity dispatcher for n signal args, or an invalid Callable
## if n is outside the 0-4 range every current EventBus signal falls within.
func _handler_for_arity(n: int) -> Callable:
	match n:
		0:
			return Callable(self, "_on_signal_0")
		1:
			return Callable(self, "_on_signal_1")
		2:
			return Callable(self, "_on_signal_2")
		3:
			return Callable(self, "_on_signal_3")
		4:
			return Callable(self, "_on_signal_4")
		_:
			return Callable()

func _on_signal_0(signal_name: String) -> void:
	_record(signal_name, [])

func _on_signal_1(a: Variant, signal_name: String) -> void:
	_record(signal_name, [a])

func _on_signal_2(a: Variant, b: Variant, signal_name: String) -> void:
	_record(signal_name, [a, b])

func _on_signal_3(a: Variant, b: Variant, c: Variant, signal_name: String) -> void:
	_record(signal_name, [a, b, c])

func _on_signal_4(a: Variant, b: Variant, c: Variant, d: Variant, signal_name: String) -> void:
	_record(signal_name, [a, b, c, d])

## Appends one entry ({"signal", "args"}, args stringified) to the ring buffer.
func _record(signal_name: String, args: Array) -> void:
	var stringified: Array = []
	for arg in args:
		stringified.append(str(arg))
	_entries = EventLogRingBuffer.append(_entries, {"signal": signal_name, "args": stringified})

## Returns a copy of the current buffered entries (oldest first, last 50 max).
func get_entries() -> Array:
	return _entries.duplicate(true)
