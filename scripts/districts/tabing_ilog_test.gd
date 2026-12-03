extends Node3D
## Root script for the tabing_ilog_test district test scene. Only responsibility
## this step: instantiate the F2 input debug overlay in debug builds.

const InputDebugOverlayScene: PackedScene = preload("res://scenes/ui/input_debug_overlay.tscn")

func _ready() -> void:
	if OS.is_debug_build():
		add_child(InputDebugOverlayScene.instantiate())
