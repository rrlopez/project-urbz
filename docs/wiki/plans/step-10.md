# Step 10 plan: Dialogue system
Goal: walk up to an NPC, press `interact`, run a node dialogue (variants via `when`, choices with `requires`/`effects`, `next`/`end`) in a focus-navigable UI; ambient barks above NPCs with per-bark `cooldown_min`. Demo: Lola Pacing + Jun-Jun intros.

## Files
- New: scripts/dialogue/dialogue_logic.gd (class_name DialogueLogic, RefCounted, pure static; matcher Callable injected like ScheduleResolver): `resolve_node(node, matcher) -> {text_key, next, end, choices}` (first `variants[]` whose `when` matches; plain node = itself; no match -> end), `visible_choices(choices, matcher)` (filters by `requires`), `resolve_text(key, inline, texts)` (key -> en.json, else inline `text`, else key).
- New: scripts/dialogue/bark_logic.gd (class_name BarkLogic, pure static): `pick_bark(barks, matcher, last_fired: Dictionary, now_min) -> {index, line_key}` (first matching entry off cooldown; key = "<npc>#<index>"), `is_ready(last, now, cooldown_min)`. Line choice: Q3.
- New: scripts/dialogue/dialogue_runner.gd (autoload `DialogueRunner`): `start(dialogue_id)`, `choose(index)`, `end()`; holds current node; runs choice effects via EffectRunner, conditions via ConditionEvaluator; emits EventBus signals only. Pauses nothing (Q4).
- New: scripts/dialogue/bark_director.gd (autoload `BarkDirector`, after NpcDirector): on minute_changed, for spawned NPCs in active district, picks a bark and emits `npc_bark` (game minutes, so cooldown follows game clock).
- New: scripts/ui/dialogue_box.gd + scenes/ui/dialogue_box.tscn (CanvasLayer: speaker Label, text Label, VBox of choice Buttons; first button grabs focus; `cancel` closes only on end-capable nodes? -> Q5). Pattern copied from action_list_menu.gd. Text-only nodes show a single "continue" button (key `ui.dialogue.continue`).
- Change: scenes/npc/npc.tscn + npc_character.gd: child Area3D `TalkArea` (collision_layer 2, group `interactable_npc`, meta/var `npc_id`, `get_display_name()`), BarkLabel3D + `show_bark(text, seconds)`.
- Change: interaction_detector.gd `_on_interact_pressed`: if target in group `interactable_npc` -> emit `EventBus.npc_talk_requested(npc_id)`; ignore interact while dialogue open. interact_prompt.gd already reads target; add NPC name path only if needed.
- Change: npc_director.gd: on `npc_bark` call `show_bark` on that NPC (it owns NpcCharacter refs).
- Change: data_registry.gd `_type_for_path`: `dialogue/barks/*` -> type `barks` (else barks collide with dialogue ids under type `dialogue`; key = `npc`).
- Change: event_bus.gd, project.godot (autoloads, input actions), data_validator.gd + tools/validate_data.py, data/text/en.json.
- New data: data/dialogue/lola_pacing_intro.json, data/dialogue/jun_jun_pacheco_intro.json, data/dialogue/barks/lola_pacing.json, data/dialogue/barks/jun_jun_pacheco.json.

## Data / schema (templates section 7; conditions s1, effects s2/18.4)
Dialogue: `id` (= filename), `speaker` (npc id), `start`, `nodes{}`; node has `variants[]` OR `text_key` (+ optional `choices[]` / `next` / `end`). Variant: `when`, `text_key`, `next`|`end`. Choice: `text_key`, optional `requires`, optional `effects[]`, exactly one of `next`|`end:true`.
NPC -> dialogue link is not in section 3: plan uses convention `<npc_id>_intro` (Q1).
Each intro: greeting variants (`not_flag: met_<npc>` first, `{}` default); one choice `set_flag`, one choice `relationship_delta {npc, amount}` (stub -> print + effect_stubbed); a `pc.leave` end choice. Lines short, warm/sarcastic; humor at situations not people. Keys `lola.*`, `junjun.*`, `pc.*`, `bark.<npc>.*`.
Barks: `npc`, `barks[]` of `{when, lines[] (keys), cooldown_min:int>0}`; time_between morning + one `{}`-ish ambient entry per NPC.
Validation (both validators): id/filename, snake_case; speaker/npc exists in npcs; start in nodes; every `next` resolves; variant/choice has exactly one of next/end; text_key exists in en.json; effects keys known (EffectRunner keys + stubs); barks lines keys exist, cooldown_min positive int.

## Signals / autoloads / input
- EventBus: `npc_talk_requested(npc_id)`, `dialogue_started(dialogue_id)`, `dialogue_line_shown(speaker_id, text, choices: Array)` (choices = resolved strings), `dialogue_choice_made(index)`, `dialogue_ended(dialogue_id)`, `npc_bark(npc_id, text_key)`.
- Autoloads: DialogueRunner, BarkDirector.
- InputMap (new, ADR-0010): `dialogue_choice_1..4` = keys 1-4; handled only by dialogue_box while open. Controller face buttons: Q2 (A/B already = interact/cancel).

## Tasks (ordered)
1. DialogueLogic + tests (no scene). 2. BarkLogic + tests. 3. Registry barks type + test. 4. Content JSON + en.json keys; run validate_data.py. 5. Validators (py + gd) + bad fixtures. 6. NPC TalkArea + detector hook; manual: prompt shows on NPC. 7. DialogueRunner + tests via injected matcher/fake effects. 8. DialogueBox UI, focus + 1-4. 9. BarkDirector + label. 10. check_all.sh.

## Tests
test_dialogue_logic.gd (first match wins; unmet `when` skipped; plain node; text fallback), test_dialogue_choices.gd (`requires` hides choice; effects run: flag set, relationship_delta fires effect_stubbed; end vs next), test_bark_logic.gd (cooldown blocks until elapsed, per-entry independence, unmatched skipped), test_dialogue_runner.gd (start both demo dialogues end-to-end), validator fixtures.

## Godot APIs to verify (verify-api)
Area3D as child of CharacterBody3D collision layers; Label3D billboard/visibility timer (SceneTreeTimer); Button.grab_focus / focus_neighbor; InputEventKey in project.godot (`physical_keycode`) for KEY_1..4; set_input_as_handled to stop interact re-triggering.

## Risks
`interact` press that opens dialogue may also confirm first button same frame -> consume event. Barks under type `dialogue` collision if registry not changed.

## Decisions (user, 2026-12-04)
1. NPC -> dialogue: convention `<npc_id>_intro`, no NPC schema change.
2. Dialogue pauses player input (lock, like action_runner) and GameClock while open.
3. `cancel` exits dialogue at any node, not just `end: true`.
4. Barks: random matching line via `GameState.next_roll()`, shown ~4s. Controller choices 1-2 = X/Y, 3-4 = LB/RB, active only while dialogue is open (no permanent rebind).
5. Relationship value storage deferred to Step 12; `relationship_delta` stays a stub effect this step.
