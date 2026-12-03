# Status

## Current step
Prompt sequence Step 1 done (project setup and camera).

## Last completed
Step 1: tabing_ilog_test district scene (ground, 4 box buildings, lighting), orthographic FollowCamera (45-degree fixed angle, smooth follow, zoom clamped via zoom_in/zoom_out actions, no panning), placeholder capsule player (no movement yet). GUT tests for camera math. check_all.sh passes (5/5 tests).

## Next
Prompt 2: player movement (keyboard and controller) and InputMap-driven CharacterBody3D control.

## Known issues
None yet.

## Blocked
None.

## Open design decisions pending
See docs/wiki/open-questions.md: exact camera pitch/yaw/zoom/follow-speed tuning, whether camera tuning moves to a /data config file, whether tabing_ilog_test becomes the main scene.
