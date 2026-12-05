# GDScript rules
- Typed GDScript everywhere (typed vars, params, returns). snake_case files and functions, PascalCase classes.
- One responsibility per script. Systems are autoloads or nodes communicating through EventBus signals, not direct references.
- Content comes from the DataRegistry (JSON), never hardcoded.
- Player is CharacterBody3D moved directly; the navmesh is for NPCs.
- Use InputMap action names only. No raw key codes.
- Every new public function gets a one-line comment. Add or update a test when behavior changes.
- Verify any Godot API you are not certain of (skill: verify-api).
- Do NOT use `Engine.get_singleton("AutoloadName")` for GDScript autoloads — it always returns null. From a RefCounted/static context use `(Engine.get_main_loop() as SceneTree).root.get_node_or_null("AutoloadName")` with a null guard on tree. From a Node context use `get_node_or_null("/root/AutoloadName")` instead of bare `get_node()` when the autoload may not exist yet.
