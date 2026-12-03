# Status

## Current step
Prompt sequence Step 3 done (interactables, prompts, action lists).

## Last completed
Step 3: JSON-driven Interactable component (data/objects/{fridge,bed,shower,tv,water_pump_poso}.json, data/text/en.json), nearest-target detection (InteractionMath, 2.0m radius/120deg cone), outline highlight, device-correct text glyph prompt (InputGlyphs), navigable action list menu (focus wrap, mouse hover/click, cancel consumed before pause), ActionRunner (input lock, auto-walk past 1.2m/stop 1.0m, timed progress bar, hold-to-confirm for risky actions, console-print effects). tools/validate_data.py extended with objects/label_key checks. GUT tests for interaction math, glyphs, object loader, action list menu. check_all.sh passes (52/52 tests). Reviewer found no blocking issues.

## Next
Prompt 4: Clock, days and calendar (game clock autoload, time of day, speed control, day/season progression, lighting).

## Known issues
None yet.

## Blocked
None.

## Open design decisions pending
See docs/wiki/open-questions.md: camera tuning, whether tabing_ilog_test becomes the main scene, Step 2 input tuning placeholders, and Step 3 placeholders (detection radius/cone, auto-walk thresholds, duration scaling, text-only glyphs, new optional `risky` action field added to the data template — flagged for user confirmation since it extends a source-of-truth design doc without prior sign-off, per this session's standing instruction to proceed through Steps 3-5 without per-step confirmation).
