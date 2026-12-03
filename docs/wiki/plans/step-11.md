# Step 11 plan: Reputation, factions and Kuwaderno
Goal: Trust/Influence/faction standings, debts, promises, clues live in GameState with change signals; `add_trust`, `add_influence`, `faction_delta`, `add_debt`, `add_clue`, promise effect work; Kuwaderno UI (toggle `notebook`, K/Tab/Y) with Debts/Promises/Clues/People tabs; HUD Trust/Influence; debug button adds 3 clues + 2 debts.

## Files
- Change: scripts/core/game_state.gd: add `debts: Array` (save shape templates s.17: id, direction, npc, size, note_key, created_day, due_day), `promises: Array` (id, npc, text_key, due_day, state), `pinned_connections: Array` ({from,to}); funcs `add_trust(n)`, `add_influence(n)`, `add_faction(id,n)`, `add_debt(dict) -> String` (auto id `d_%03d`, created_day from GameClock), `add_clue(id)`, `set_promise(dict)` (insert or update by id), `debt_total(direction, npc) -> int`, `debt_value(size) -> int`. Each emits an EventBus signal. Extend `reset()`. Keep `clues` Dictionary (already used by `clue` condition).
- Change: scripts/core/effect_runner.gd: route add_trust/add_influence/faction_delta/add_clue through GameState funcs (so signals fire); remove `add_debt` from STUBBED_KEYS and implement; add promise effect (key per Q1).
- Change: scripts/core/condition_evaluator.gd: implement `debt` condition (s.1: direction, npc, gte) via `debt_total`; remove from STUBBED_KEYS.
- Change: tools/validate_data.py + scripts/core/data_validator.gd: move add_debt to live keys; validate payload (direction in {owed_to_player, owed_by_player}, npc exists, size in {small,medium,large}, note_key in en.json if present); promise effect key; validate debt_sizes.json.
- New data: data/rules/debt_sizes.json `{ "small": 1, "medium": 3, "large": 5 }` (PLACEHOLDER values, Q2). Registry type per existing `rules/` routing (check data_registry `_type_for_path`).
- New data: data/debug/kuwaderno_samples.json: 3 clues (ids + title/desc keys) and 2 debts (one each direction, Lola Pacing / Jun-Jun) + 1 pinned connection. Clue text needs a home: Q3.
- Change: data/dialogue/lola_pacing_intro.json and jun_jun_pacheco_intro.json: one choice adds `add_debt`, one adds `add_clue` (satisfies test criterion). Text keys in data/text/en.json (`kuwaderno.*`, `debt.*`, `clue.*`, `faction.*`, `hud.trust`, `hud.influence`, `debug.kuwaderno_samples`).
- New: scripts/ui/kuwaderno.gd + scenes/ui/kuwaderno.tscn (CanvasLayer > Panel > TabContainer with 4 children): DebtsTab (VBox of focusable rows "<npc name> owes you / you owe <npc>: <size>" + note), PromisesTab (rows: npc, text, due_day, state), CluesTab (ClueBoard Control: card Buttons placed in a grid, strings drawn via `_draw()` draw_line between connected cards), PeopleTab (rows for NPCs that appear in debts/promises + 5 faction standings; per-NPC relationship notes deferred to Step 12). Rebuilds on EventBus change signals. Opening locks player input + pauses GameClock like DialogueRunner (Q4); `cancel` or `notebook` closes; does not open while dialogue is open.
- New: scripts/ui/kuwaderno_format.gd (class_name KuwadernoFormat, pure static): debt row text, card grid positions, People list derivation. Testable without scenes.
- New: scripts/ui/reputation_hud.gd + scenes/ui/reputation_hud.tscn: two Labels "Trust n" / "Influence n", update on signals. Add to main scene next to needs_hud.
- Change: scripts/ui/debug_panel.gd + scene: button `KuwadernoSamplesButton` -> reads data/debug/kuwaderno_samples.json via DataRegistry, runs add_clue/add_debt effects through EffectRunner. Also buttons +10/-10 Trust/Influence (reputation card requires a debug setter).
- Change: scripts/core/event_bus.gd, project.godot (autoload none new; confirm `notebook` already bound K/Tab/Y at line 96).

## Signals
EventBus: `trust_changed(value:int)`, `influence_changed(value:int)`, `faction_changed(id:String, value:int)`, `debt_added(debt:Dictionary)`, `clue_added(clue_id:String)`, `promise_changed(promise:Dictionary)`, `kuwaderno_opened()`, `kuwaderno_closed()`.

## Factions
Fixed canon list as a const in GameState: residents, machine, business, media, church_civil (ids `residents`, `machine` appear in templates; other three ids Q5).

## Tasks (ordered)
1. GameState fields/funcs + signals + tests. 2. debt_sizes.json + validators + fixtures; run validate_data.py. 3. EffectRunner routing + add_debt + promise effect + tests. 4. `debt` condition + tests. 5. KuwadernoFormat + tests. 6. reputation_hud. 7. kuwaderno scene: tabs, focus, toggle. 8. ClueBoard cards + strings. 9. Debug samples data + button. 10. Dialogue content edits. 11. check_all.sh.

## Tests
test_reputation_state.gd (add_trust/influence/faction update + emit), test_kuwaderno_state.gd (add_debt id/created_day, set_promise insert/update, add_clue idempotent, debt_total), test_effect_runner additions (add_debt no longer stubbed; promise effect), test_condition_debt.gd, test_kuwaderno_format.gd, test_kuwaderno_debug_samples.gd (3 clues + 2 debts present after running samples), test_dialogue_kuwaderno.gd (run a demo dialogue choice -> debt/clue in GameState and signal emitted), validator bad fixtures (bad direction/size/unknown npc).

## Godot APIs to verify
TabContainer focus/tab switching by controller (ui_left/right on tab bar? `TabBar` focus), `TabContainer.current_tab`, Control `_draw()` + `draw_line` + `queue_redraw()`, GridContainer/manual card positions, `focus_neighbor_*` across tabs, Tab key conflict with built-in `ui_focus_next` when `notebook` also bound to Tab.

## Risks
Tab bound to both `notebook` and `ui_focus_next` may cycle focus instead of toggling. Existing tests expecting add_debt stubbed must be updated. Running effects while UI closed must still emit (UI rebuilds on open).

## Decisions (user, 2026-12-04)
1. Promise effect key: `set_promise`. Confirmed.
4. Kuwaderno pauses GameClock and locks player input, same as DialogueRunner. Confirmed.
5. Faction ids: `residents`, `machine`, `business`, `media`, `church_civil` (5 factions, matching design brief). Confirmed.
6. Clue board: auto grid layout, strings are display-only (no drag/drop, no player-editable connections this step). Confirmed.

## Open questions (remaining, add to docs/wiki/open-questions.md)
2. debt_sizes.json values (placeholder 1/3/5) and whether debts expire at due_day — using placeholders for now.
3. Clue definition source: proposal `clue.<id>.title/.desc` text keys, no clue data file this step — using proposal for now.
5. (remainder) Faction standing range/clamping and Trust/Influence clamping still unresolved (no clamp applied) — existing open item, carries forward.
7. People tab content before Step 12 relationships — using proposal (NPCs referenced in debts/promises + faction standings) for now.
