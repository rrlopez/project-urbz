extends Node3D
## Root script for the tabing_ilog_test district test scene. Instantiates the F2 input
## debug overlay and the F1 clock debug panel, both debug-build-only.

const InputDebugOverlayScene: PackedScene = preload("res://scenes/ui/input_debug_overlay.tscn")
const DebugPanelScene: PackedScene = preload("res://scenes/ui/debug_panel.tscn")

func _ready() -> void:
	if OS.is_debug_build():
		add_child(InputDebugOverlayScene.instantiate())
		add_child(DebugPanelScene.instantiate())
