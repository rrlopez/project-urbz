---
name: verify-api
description: Verify a Godot, GDScript or addon API before using it. Use whenever unsure about a class, method, signal or CLI flag.
---
1. `grep` docs/reference/godot-api-notes.md for the symbol. If found and the Godot version matches, use it.
2. If absent, delegate to the `researcher` subagent with the exact question. Wait for its verified note.
3. After writing code, run the syntax check (tools/check_gd.sh). Trust the engine error over memory.
4. Never claim an API exists without a note or a passing check.
