# Status

## Current step
Prompt sequence Step 8 done (locations and anchors).

## Last completed
Step 8: Tabing-Ilog district has all six locations (sari_sari_store, poso, basketball_court, barangay_hall, tricycle_terminal, player_room) with named anchors in data/locations/tabing_ilog.json. LocationService autoload (after DataRegistry/EventBus) resolves (location_id, anchor) to a navmesh-snapped world position via NavigationServer3D.map_get_closest_point; returns Vector3.INF + warning for unknown IDs. Test scene got a baked NavigationRegion3D, six labelled placeholder boxes, and Locations/<id> LocationArea nodes with Marker3D anchors. F1 debug panel extended with one teleport button per location, wired through a new EventBus.debug_teleport_requested signal (not a direct reference). Anchor-name validation (non-empty, unique, snake_case) added to both tools/validate_data.py and the in-engine DataValidator. District-unlock logic (unlocks.json) explicitly deferred, not built. check_all.sh passes (205/205 tests, up from 191). Reviewer found no blocking issues; also fixed a pre-existing test-pollution bug in test_data_registry.gd (missing after_each() restore after fixture-pointed loads).

## Next
Prompt 9 (NPC basics and schedules) — continue the prompt sequence from docs/design/UGNAYAN_prompt_sequence.md.

## Known issues
None yet.

## Blocked
None.

## Open design decisions pending
See docs/wiki/open-questions.md: camera tuning, whether tabing_ilog_test becomes the main scene, placeholder defaults from Steps 2-5 (input tuning, interaction detection/auto-walk/duration scaling, the additive `risky` data-template field, clock pacing/calendar/season boundaries, needs decay/consequence placeholders beyond energy), and new Step 6 items (`need_lt` modifier key, pesos/wallet field, trust/influence/faction/city clamping ranges, debt_sizes.json, RNG seed source pending save system, "late_year" season condition value) — all to tune/decide in playtest or with the user.
