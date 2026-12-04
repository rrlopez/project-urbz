class_name IntroDirector
extends Node
## Node in the gameplay district scene (Step 20 Ordered task 6). On
## EventBus.game_started_new (MainMenu's New Game, fired by the district
## scene's own _ready once it consumes GameState.is_new_game): starts
## `arrival_first_week` (data/quests/arrival_first_week.json, already built
## in Step 14) and plays `intro_arrival` (data/dialogue/intro_arrival.json,
## new this step) — the arrival lines + Lola Pacing's existing first-debt
## choice + the "kuwaderno_found" flag gate (Decision, docs/wiki/open-questions.md).

func _ready() -> void:
	get_node("/root/EventBus").game_started_new.connect(_on_game_started_new)

func _on_game_started_new() -> void:
	get_node("/root/QuestRunner").start_quest("arrival_first_week")
	get_node("/root/DialogueRunner").start("intro_arrival")
