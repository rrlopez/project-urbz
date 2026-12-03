class_name NpcCharacter
extends CharacterBody3D
## One spawned NPC's movement/visuals. Walks toward NpcDirector-assigned
## targets via NavigationAgent3D (navmesh is for NPCs per gdscript.md), or
## snaps instantly (big time jump, district (re)activation). Floating
## name/activity Label3D children are debug-friendly (npc-schedules.md: a
## floating activity text above the NPC's head, toggle-able).

@export var walk_speed: float = 3.0
const GRAVITY: float = 9.8

@onready var _nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var _name_label: Label3D = $NameLabel3D
@onready var _activity_label: Label3D = $ActivityLabel3D

func _ready() -> void:
	_activity_label.visible = false

## Sets the NPC's display name (shown on the always-visible Label3D above its head).
func set_display_name(text: String) -> void:
	_name_label.text = text

## Sets a new walk target; _physics_process paths toward it via NavigationAgent3D.
func set_target(world_pos: Vector3) -> void:
	_nav_agent.target_position = world_pos

## Instantly moves the NPC to world_pos, bypassing pathing (e.g. a big time
## jump or entering/activating this NPC's district), and clears the nav
## target so it doesn't then try to walk back to an older position.
func snap_to(world_pos: Vector3) -> void:
	global_position = world_pos
	velocity = Vector3.ZERO
	_nav_agent.target_position = world_pos

## Sets the floating activity text above the NPC's head.
func set_activity_text(text: String) -> void:
	_activity_label.text = text

## Shows/hides the activity Label3D (debug toggle, EventBus.debug_npc_activity_toggled).
func set_activity_label_visible(value: bool) -> void:
	_activity_label.visible = value

func _physics_process(delta: float) -> void:
	if _nav_agent.is_navigation_finished():
		velocity.x = 0.0
		velocity.z = 0.0
	else:
		var next_pos: Vector3 = _nav_agent.get_next_path_position()
		var to_next: Vector3 = Vector3(next_pos.x - global_position.x, 0.0, next_pos.z - global_position.z)
		if to_next.length() > 0.05:
			var direction: Vector3 = to_next.normalized()
			velocity.x = direction.x * walk_speed
			velocity.z = direction.z * walk_speed
		else:
			velocity.x = 0.0
			velocity.z = 0.0
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()
