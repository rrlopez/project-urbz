class_name OcclusionTuning
extends Resource
## Tunable camera-occlusion constants (world_layout.md 3.7): fade timing,
## how many NPCs are tracked, and ray heights/target height for the
## occlusion test. Loaded from a .tres resource instead of hardcoded
## (placeholder values logged in docs/wiki/open-questions.md, Step 21A q2).

## Minimum opacity multiplier a faded building's dither pattern reaches
## (0.0 = fully see-through at max fade, matches `fade` shader uniform's
## upper bound since the uniform itself IS the discard threshold).
@export var fade_alpha: float = 1.0
## Fade-in/out speed, in `fade` units per second (OcclusionLogic.step_fade).
@export var fade_speed: float = 4.0
## Minimum seconds a building stays faded after its last tracked target
## left occlusion, before it's allowed to start un-fading (prevents flicker).
@export var hold_time: float = 0.4
## Max number of nearest NPCs tracked by the occlusion test, in addition to
## the player and the current interaction/dialogue/quest target.
@export var max_tracked_npcs: int = 3
## Ray origin heights (meters, relative to a tracked target's feet) used for
## the multi-ray occlusion test (feet/torso/head).
@export var ray_heights: PackedFloat32Array = PackedFloat32Array([0.2, 0.9, 1.6])
## Target height (meters) used to estimate ray_heights when a target's own
## collider height isn't available (placeholder default; matches the player/
## NPC capsule heights of ~1.6-1.8m).
@export var target_height: float = 1.8
