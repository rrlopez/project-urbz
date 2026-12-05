class_name NpcCharacter
extends CharacterBody3D
## One spawned NPC's movement/visuals. Walks toward NpcDirector-assigned
## targets via NavigationAgent3D (navmesh is for NPCs per gdscript.md), or
## snaps instantly (big time jump, district (re)activation). Floating
## name/activity Label3D children are debug-friendly (npc-schedules.md: a
## floating activity text above the NPC's head, toggle-able).

@export var walk_speed: float = 3.0
const GRAVITY: float = 9.8

## Faction -> capsule color (art bible palette, docs/design/UGNAYAN_art_bible_for_google_flow.md
## "Faction color language"); unknown/empty faction falls back to Concrete Warm Gray.
const FACTION_COLORS: Dictionary = {
	"residents": Color(0.1216, 0.6196, 0.6039), # Dagat Teal
	"local_government": Color(0.1490, 0.1961, 0.3569), # Midnight Blue
	"tricycle_operators": Color(0.8392, 0.2706, 0.2549), # Jeepney Red
	"church_civil": Color(0.3608, 0.5608, 0.3529), # Seaweed Green
	"vergara_land": Color(0.9098, 0.2471, 0.5490), # Neon Magenta
}
const DEFAULT_FACTION_COLOR: Color = Color(0.7255, 0.698, 0.651) # Concrete Warm Gray

## Shared silhouette material (Step 21A occlusion): one ShaderMaterial resource
## applied as material_overlay on every NpcCharacter's mesh; OcclusionManager
## drives its per-instance tint_color/alpha via set_occlusion_silhouette.
const SilhouetteMaterial: ShaderMaterial = preload("res://assets/materials/occlusion_silhouette.tres")

## Faction -> silhouette tint (same art-bible palette as FACTION_COLORS; Step
## 21A placeholder choice, open-questions.md q3: one flat tint per faction
## instead of the art bible's 3-color-per-faction palettes).
const FACTION_SILHOUETTE_TINTS: Dictionary = FACTION_COLORS
const DEFAULT_SILHOUETTE_TINT: Color = DEFAULT_FACTION_COLOR

@onready var _nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var _name_label: Label3D = $NameLabel3D
@onready var _activity_label: Label3D = $ActivityLabel3D
@onready var _talk_area: TalkArea = $TalkArea
@onready var _bark_label: Label3D = $BarkLabel3D
@onready var _mesh: MeshInstance3D = $MeshInstance3D

var _display_name: String = ""
var _bark_token: int = 0
var _faction: String = ""

func _ready() -> void:
	_activity_label.visible = false
	_bark_label.visible = false
	_nav_agent.velocity_computed.connect(_on_velocity_computed)
	_mesh.material_overlay = SilhouetteMaterial
	set_occlusion_silhouette(false)

## Sets the NPC's display name (shown on the always-visible Label3D above its head).
func set_display_name(text: String) -> void:
	_display_name = text
	_name_label.text = text

## Returns the display name set via set_display_name (used by TalkArea.get_display_name()
## and DialogueBox's speaker label).
func get_display_name() -> String:
	return _display_name

## Sets this NPC's data id on its TalkArea child, so InteractionDetector's "interact"
## handler knows which dialogue/bark data to use (NpcDirector.spawn_district).
func set_npc_id(id: String) -> void:
	_talk_area.npc_id = id

## Colors this NPC's capsule mesh by faction (Step 21 readability pass), so
## players can read factions on sight (art bible "Faction color language").
func set_faction_color(faction: String) -> void:
	_faction = faction
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = FACTION_COLORS.get(faction, DEFAULT_FACTION_COLOR)
	_mesh.material_override = material

## Shows/hides this NPC's occlusion silhouette (Step 21A, world_layout.md
## 3.7): tinted by this NPC's faction color (open-questions.md q3 placeholder
## - a single flat tint, not the art bible's 3-color-per-faction palettes),
## fully transparent (alpha 0) when not occluded rather than detaching the
## overlay material each frame.
func set_occlusion_silhouette(occluded: bool) -> void:
	var tint: Color = FACTION_SILHOUETTE_TINTS.get(_faction, DEFAULT_SILHOUETTE_TINT)
	var alpha: float = 0.6 if occluded else 0.0
	_mesh.set_instance_shader_parameter("tint_color", Color(tint.r, tint.g, tint.b, alpha))

## Shows an ambient bark line above the NPC's head for `seconds`, then hides it (unless
## a newer show_bark call has already replaced it, tracked via _bark_token).
func show_bark(text: String, seconds: float) -> void:
	_bark_token += 1
	var token: int = _bark_token
	_bark_label.text = text
	_bark_label.visible = true
	get_tree().create_timer(seconds).timeout.connect(_on_bark_timeout.bind(token))

## Hides the bark label, unless a newer bark has already started (stale timer no-op).
func _on_bark_timeout(token: int) -> void:
	if token == _bark_token:
		_bark_label.visible = false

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
	var desired_velocity: Vector3 = Vector3(0.0, velocity.y, 0.0)
	if is_on_floor():
		desired_velocity.y = 0.0
	else:
		desired_velocity.y -= GRAVITY * delta
	if not _nav_agent.is_navigation_finished():
		var next_pos: Vector3 = _nav_agent.get_next_path_position()
		var to_next: Vector3 = Vector3(next_pos.x - global_position.x, 0.0, next_pos.z - global_position.z)
		if to_next.length() > 0.05:
			var direction: Vector3 = to_next.normalized()
			desired_velocity.x = direction.x * walk_speed
			desired_velocity.z = direction.z * walk_speed
	_nav_agent.set_velocity(desired_velocity)

## Handler for NavigationAgent3D.velocity_computed: applies the
## avoidance-adjusted velocity (so NPCs sharing a crowded area, e.g. several
## called to the same schedule anchor, steer around each other instead of
## walking through/overlapping) and moves the body.
func _on_velocity_computed(safe_velocity: Vector3) -> void:
	velocity = safe_velocity
	move_and_slide()
