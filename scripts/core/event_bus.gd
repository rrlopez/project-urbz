extends Node
## Autoload. Global signal bus so systems communicate without direct references.

## Emitted by InputDevice when the last-used input device changes (keyboard/mouse vs controller).
signal input_device_changed(device: int)

## Emitted by InteractionDetector when the nearest in-range interactable changes (null when none).
signal interact_target_changed(target: Node)
## Emitted by InteractionDetector/ActionListMenu when the player requests the action list for target.
signal action_list_requested(target: Node)
## Emitted by ActionRunner when a timed action begins.
signal action_started(object_id: String, action_id: String, duration_s: float)
## Emitted by ActionRunner every frame an action is running, with elapsed/duration ratio.
signal action_progress(ratio: float)
## Emitted by ActionRunner when a timed action completes.
signal action_finished(object_id: String, action_id: String)

## Emitted by GameClock every in-game minute that passes.
signal minute_changed(total_minutes: int)
## Emitted by GameClock when the in-game hour changes.
signal hour_changed(hour: int)
## Emitted by GameClock when the in-game day changes.
signal day_changed(day_index: int)
## Emitted by GameClock when the computed day type (weekday/weekend/payday) changes.
signal day_type_changed(day_type: String)
## Emitted by GameClock when the pause state or speed preset changes.
signal time_speed_changed(speed_index: int, paused: bool)

## Emitted by Needs whenever a need's value changes (decay or delta).
signal need_changed(need_id: String, value: float)
## Emitted by Needs when a need crosses into or out of its critical threshold.
signal need_critical_changed(need_id: String, is_critical: bool)
## Emitted by ActionRunner on action finish, once per needs[] entry, requesting Needs apply it.
signal need_delta_requested(need_id: String, amount: float)

## Emitted by GameState when a world flag is set or cleared via set_flag.
signal flag_set(flag_id: String, value: bool)
## Emitted by GameState when a city variable changes via set_city.
signal city_var_changed(var_id: String, value: float)
## Emitted by EffectRunner when an effect key has no live handler yet (system not built).
signal effect_stubbed(effect_key: String)

## Emitted by DebugPanel's teleport buttons; district scripts move the player
## to LocationService.get_anchor_position(location_id) on this signal.
signal debug_teleport_requested(location_id: String)

## Emitted by NpcDirector whenever an NPC's resolved schedule block's location
## or activity changes (new block, override, or day-type change).
signal npc_block_changed(npc_id: String, location_id: String, activity: String)
## Emitted by DebugPanel's NPC-activity-text toggle button.
signal debug_npc_activity_toggled(visible: bool)

## Emitted by InteractionDetector when the player presses "interact" on an NPC's TalkArea.
signal npc_talk_requested(npc_id: String)
## Emitted by DialogueRunner.start() once a dialogue begins.
signal dialogue_started(dialogue_id: String)
## Emitted by DialogueRunner whenever the current node's resolved text/choices change.
signal dialogue_line_shown(speaker_id: String, text: String, choices: Array)
## Emitted by DialogueRunner.choose() with the chosen choice's index.
signal dialogue_choice_made(index: int)
## Emitted by DialogueRunner.end() when a dialogue closes.
signal dialogue_ended(dialogue_id: String)
## Emitted by BarkDirector when a spawned NPC's picked bark line is ready to show.
signal npc_bark(npc_id: String, text_key: String)

## Emitted by GameState.add_trust whenever Community Trust changes.
signal trust_changed(value: int)
## Emitted by GameState.add_influence whenever Influence changes.
signal influence_changed(value: int)
## Emitted by GameState.add_faction whenever a faction's standing changes.
signal faction_changed(id: String, value: int)
## Emitted by GameState.add_debt whenever a new debt is recorded.
signal debt_added(debt: Dictionary)
## Emitted by GameState.add_clue whenever a clue is collected.
signal clue_added(clue_id: String)
## Emitted by GameState.set_promise whenever a promise is inserted or updated.
signal promise_changed(promise: Dictionary)
## Emitted by KuwadernoPanel when it opens.
signal kuwaderno_opened()
## Emitted by KuwadernoPanel when it closes.
signal kuwaderno_closed()
## Emitted by PauseMenu/SaveMenu/ActionListMenu when any of them opens (Step 21
## readability pass: TutorialPrompt hides while one is open).
signal menu_opened()
## Emitted by PauseMenu/SaveMenu/ActionListMenu when any of them closes.
signal menu_closed()

## Emitted by GameState.add_trait whenever an NPC trait's value changes.
signal npc_trait_changed(npc_id: String, trait_id: String, value: float)
## Emitted by GameState.add_memory whenever a memory is added or refreshed for an NPC.
signal npc_memory_added(npc_id: String, tag: String)

## Emitted by GameState.set_quest_state whenever a quest/web's state changes.
signal quest_state_changed(quest_id: String, state: String)
## Emitted by QuestRunner whenever a quest node's current objective completes.
signal quest_objective_completed(quest_id: String, objective_id: String)
## Emitted by QuestRunner when a quest node's timer expires (before it fails the node).
signal quest_timer_expired(quest_id: String, timer_id: String)
## Emitted by DialogueRunner.choose() when the chosen choice has a `choice_id` field.
signal quest_choice_made(choice_id: String)
## Emitted when the player enters a location's trigger area. NOTE: nothing in
## the game currently emits this (no LocationArea trigger volumes exist yet);
## QuestRunner listens for it to drive `go_to` objectives — see
## docs/wiki/open-questions.md.
signal location_entered(location_id: String)

## Emitted by GameState.add_relationship whenever an NPC relationship value changes.
signal relationship_changed(npc_id: String, value: int)
## Emitted by GameState.add_schedule_override whenever an NPC's forced override set changes.
signal schedule_overrides_changed(npc_id: String)

## Emitted by GameState.set_npc_state whenever an NPC's lifecycle state changes.
signal npc_state_changed(npc_id: String, state: String)
## Emitted by GameState.spawn_npc when a new NPC is added to spawned_npcs.
signal npc_spawned(npc_id: String)
## Emitted by GameState.set_npc_home whenever an NPC's home-location override changes.
signal npc_home_changed(npc_id: String, location_id: String)
## Emitted by DebugPanel's "Run daily rules now" button to request an
## immediate NpcLifecycle tick (life events/world rules/vacancies) without
## waiting for a real day_changed crossing.
signal debug_lifecycle_tick_requested()

## Emitted by CityVisuals.recompute() when a world_state's active/inactive
## status changes (systems/city-state.md `visual_thresholds`).
signal city_world_state_changed(world_state: String, active: bool)

## Emitted by GameState.start_rumor whenever a rumor starts spreading.
signal rumor_started(id: String)
## Emitted by GameState.set_rumor_reach whenever a rumor's reach changes (RumorSystem tick).
signal rumor_spread(id: String, reach: float)
## Emitted by GameState.believe_rumor when a rumor's effects_when_believed have run.
signal rumor_believed(id: String)
## Emitted by GameState.correct_rumor when a correction stops a rumor's spread.
signal rumor_corrected(id: String, correction_id: String)
## Emitted by GameState.unlock_service whenever a new service id is unlocked (data_templates.md section 3 `services`).
signal service_unlocked(id: String)
## Emitted by FastTravel.travel whenever the player uses fast travel to stop_id;
## district scripts handle the actual teleport the same way as debug_teleport_requested.
signal fast_travel_requested(stop_id: String)

## Emitted by EffectRunner's `play_event` effect; EventRunner listens and
## starts that scripted event (avoids EffectRunner holding a direct reference).
signal play_event_requested(id: String)
## Emitted by EventRunner.play_event when a scripted event's convene/dialogue begins.
signal scripted_event_started(id: String)
## Emitted by EventRunner once a scripted event's outcome has resolved and its effects ran.
signal scripted_event_resolved(id: String, outcome_id: String)

## Emitted by SaveManager.save_slot once a slot's save file has been written.
signal game_saved(slot: int)
## Emitted by SaveManager.load_slot once a slot's save file has been restored into
## GameState/GameClock/Needs/the player; NpcDirector resyncs schedules/positions on this.
signal game_loaded(slot: int)

## Emitted by the gameplay scene's own _ready() once it consumes
## GameState.is_new_game == true (Step 20 MainMenu "New Game"); IntroDirector
## starts the arrival dialogue/quest on this.
signal game_started_new()
## Emitted by TutorialDirector when a tutorial step's prompt becomes visible.
signal tutorial_step_shown(id: String)
## Emitted by TutorialDirector when a tutorial step's completion condition is met.
signal tutorial_step_completed(id: String)
## Emitted by PauseMenu's Main Menu button before leaving the gameplay scene.
signal main_menu_requested()

## Emitted by LabScenarioRunner after each scenario run; EventLog records it automatically.
signal lab_scenario_result(scenario_id: String, passed: bool, detail: String)

## Emitted by GameState.set_stat when a player stat value changes.
signal stat_changed(stat_id: String, value: int)
## Emitted by GameState.add_skill_xp when XP is applied to a skill.
signal skill_xp_gained(skill_id: String, amount: float, breakdown: Dictionary)
## Emitted by GameState.add_skill_xp when a skill levels up.
signal skill_level_up(skill_id: String, level: int)
## Emitted by GameState when a skill's milestone level unlocks a perk choice.
signal perk_choice_available(skill_id: String, level: int, perk_ids: Array)
## Emitted by GameState when Growth Points balance changes.
signal growth_points_changed(total: int)
