class_name TalkArea
extends Area3D
## Child Area3D of an NpcCharacter (scenes/npc/npc.tscn): the interactable
## surface InteractionDetector picks up to start dialogue (step-10 plan task
## 6). Group `interactable_npc` lets InteractionDetector treat it like an
## Interactable without requiring that class; npc_id is set by NpcDirector on
## spawn (NpcCharacter.set_npc_id) and read back by
## interaction_detector.gd's _on_interact_pressed to emit
## EventBus.npc_talk_requested(npc_id).

## data/npcs/<npc_id>.json id of the NpcCharacter this TalkArea belongs to.
var npc_id: String = ""

func _ready() -> void:
	add_to_group("interactable_npc")

## Returns the parent NpcCharacter's display name, mirroring Interactable.get_display_name()
## so interact_prompt.gd can show a prompt without special-casing NPC targets.
func get_display_name() -> String:
	var parent: Node = get_parent()
	if parent != null and parent.has_method("get_display_name"):
		return String(parent.call("get_display_name"))
	return npc_id
