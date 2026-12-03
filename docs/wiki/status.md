# Status

## Current step
Prompt sequence Step 7 done (data loader and validator).

## Last completed
Step 7: DataRegistry autoload (first in project.godot, before EventBus) recursively loads all /data JSON into type/ID dictionaries, with debug-only, log-only validation (DataValidator: required fields, duplicate IDs, dangling refs to needs/text-keys) that never blocks startup. Sample files data/items/pandesal_bag.json, stamped_clearance.json, data/locations/tabing_ilog.json added verbatim from the data templates. tools/validate_data.py extended with matching item/location checks to stay consistent with the in-engine validator. Broken/duplicate/dangling-ref/parse-error fixtures live under tests/fixtures/ (outside /data) so check_all.sh stays green. check_all.sh passes (191/191 tests). Reviewer found no issues.

## Next
Prompt 8 (locations and anchors) — continue the prompt sequence from docs/design/UGNAYAN_prompt_sequence.md.

## Known issues
None yet.

## Blocked
None.

## Open design decisions pending
See docs/wiki/open-questions.md: camera tuning, whether tabing_ilog_test becomes the main scene, placeholder defaults from Steps 2-5 (input tuning, interaction detection/auto-walk/duration scaling, the additive `risky` data-template field, clock pacing/calendar/season boundaries, needs decay/consequence placeholders beyond energy), and new Step 6 items (`need_lt` modifier key, pesos/wallet field, trust/influence/faction/city clamping ranges, debt_sizes.json, RNG seed source pending save system, "late_year" season condition value) — all to tune/decide in playtest or with the user.
