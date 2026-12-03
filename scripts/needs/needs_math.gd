class_name NeedsMath
extends RefCounted
## Pure, static math for the needs system: decay, delta application, clamping,
## critical-threshold checks and effect-shape normalization. No state, no I/O.

## Clamps a need value to the valid 0..100 range.
static func clamp_value(value: float) -> float:
	return clampf(value, 0.0, 100.0)

## Returns a new values Dictionary with every need in defs decayed by
## decay_per_hour * hours, clamped to 0..100. defs is the parsed needs.json
## "needs" array; values not present in defs are left untouched.
static func apply_decay(values: Dictionary, defs: Array, hours: int) -> Dictionary:
	var result: Dictionary = values.duplicate()
	for def_variant in defs:
		var need_def: Dictionary = def_variant
		var need_id: String = String(need_def.get("id", ""))
		if not result.has(need_id):
			continue
		var decay_per_hour: float = float(need_def.get("decay_per_hour", 0.0))
		var current: float = float(result[need_id])
		result[need_id] = clamp_value(current - decay_per_hour * hours)
	return result

## Returns a new values Dictionary with need_id shifted by amount, clamped.
## Other entries are unchanged; a missing need_id is a no-op.
static func apply_delta(values: Dictionary, need_id: String, amount: float) -> Dictionary:
	var result: Dictionary = values.duplicate()
	if not result.has(need_id):
		return result
	result[need_id] = clamp_value(float(result[need_id]) + amount)
	return result

## True when value is at or below its critical threshold (D5: <=, not <).
static func is_critical(value: float, critical: float) -> bool:
	return value <= critical

## Normalizes one effect entry to {"need": String, "amount": float}, accepting
## both the object-action shape {"need": id, "amount": n} and the shared
## effect-language shape {"need_delta": {"need": id, "amount": n}} (data
## templates sections 10/11). Returns an empty Dictionary if neither shape matches.
static func effect_to_delta(entry: Dictionary) -> Dictionary:
	if entry.has("need_delta") and entry["need_delta"] is Dictionary:
		var inner: Dictionary = entry["need_delta"]
		if inner.has("need"):
			return {"need": String(inner.get("need", "")), "amount": float(inner.get("amount", 0.0))}
		return {}
	if entry.has("need"):
		return {"need": String(entry.get("need", "")), "amount": float(entry.get("amount", 0.0))}
	return {}
