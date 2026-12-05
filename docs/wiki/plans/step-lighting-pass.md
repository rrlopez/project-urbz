# Plan: Lighting pass - day/night scene coloring (polish/bugfix on Step 4)

## Goal
User request: make the whole scene's day/night coloring read properly and fix the existing lighting. Root defect: `DayNightLighting` only drives the DirectionalLight3D; the `tabing_ilog_test.tscn` Environment (flat sky-blue `background_color`, fixed ambient 0.3) never changes, so night keeps a midday sky and ambient. Art bible line 29 backs this: "Strong ambient color shifts for time of day." Keep the Step 4 palette (night dim blue, dawn/dusk warm orange, day white) and the D6 keyframe windows. No new art style, no gameplay.

## Files
- Change: scripts/resources/clock_tuning.gd - add per-keyframe env fields next to the existing sun ones (same night/dawn_dusk/day pattern): `night_sky_color`, `dawn_dusk_sky_color`, `day_sky_color` (day = current 0.5294,0.7294,0.8588); `night_ambient_color`, `dawn_dusk_ambient_color`, `day_ambient_color`; `night_ambient_energy`, `dawn_dusk_ambient_energy`, `day_ambient_energy` (day = current 0.3 / color 0.5,0.5,0.52). Optional, gated on open q3: `sun_yaw_rise_deg`, `sun_yaw_set_deg`.
- Change: resources/clock_tuning.tres - placeholder values (logged as open question).
- Change: scripts/core/clock_math.gd - generalize the existing `_sun_lerp`/`_half_lerp` keyframe blend into a public `keyframe_color(minute, tuning, night, dawn_dusk, day)` / `keyframe_float(...)`; `sun_color`/`sun_energy` call it (behavior unchanged, existing tests stay green). Add `sky_color`, `ambient_color`, `ambient_energy` wrappers.
- New: scripts/world/environment_lighting.gd (`class_name EnvironmentLighting extends Node`; `environment_path: NodePath` to a WorldEnvironment, `tuning: ClockTuning`; on `EventBus.minute_changed` sets `environment.background_color`, `ambient_light_color`, `ambient_light_energy`). Sibling to DayNightLighting, keeping one responsibility per script. Only writes to the Environment, never creates one.
- Change: scenes/districts/tabing_ilog_test.tscn - add EnvironmentLighting node; move the Environment sub_resource to a shared resources/world/district_environment.tres (scope below); tonemap/shadow tweaks only if open q2 is approved.
- Docs: clock-calendar.md spec card (env keyframes), godot-api-notes.md entries, open-questions.md entries, status.md.

## Scope
Only tabing_ilog_test.tscn is a gameplay scene. main_menu.tscn has no WorldEnvironment; scenes/spikes/toon_spike.tscn has one but is a spike (leave it alone). Decided with the user: extract the Environment to `resources/world/district_environment.tres` and give EnvironmentLighting a NodePath, matching how DayNightLighting is wired, so Step 22 district/chunk scenes reuse both without a redo. Note: a shared .tres Environment is one instance, so runtime edits affect every scene using it. That is fine because one district is active at a time. Do NOT build streaming-specific hooks now.

Decided with the user: add the sun's east-to-west yaw sweep (open q3, approved) alongside the existing pitch. Skip fog/haze this pass (open q4, declined) — sky color + ambient only. Glow/bloom stays out of scope (open q5, confirmed).

## Data / schema
None in /data. ClockTuning is a .tres engine-tuning resource, not content (same as Step 4/21A).

## Signals / autoloads
No new signals/autoloads. Listens to existing `EventBus.minute_changed`; reads `GameClock.total_minutes` on _ready (same as DayNightLighting).

## Godot APIs to verify (verify-api, BEFORE task 3)
1. Runtime writes to `WorldEnvironment.environment.background_color`, `ambient_light_color`, `ambient_light_energy` take effect each frame under `--rendering-driver opengl3` (headless set/readback; the visual check is manual).
2. `DirectionalLight3D` shadow props under Compatibility: `directional_shadow_mode`, `directional_shadow_max_distance`, `shadow_bias`/`shadow_normal_bias`, `shadow_blur`; project setting `rendering/lights_and_shadows/directional_shadow/size` and soft-shadow filter quality. Do they apply on Compatibility/Web?
3. `Environment.fog_enabled`, `fog_light_color`, `fog_density` (non-volumetric depth fog) in Compatibility. Verify only; fog is NOT in scope unless open q4 says yes.
4. Whether `ambient_light_sky_contribution` matters with `AMBIENT_SOURCE_COLOR`=2 (expected: no).
5. Rotating `rotation_degrees.y` on a DirectionalLight3D combined with X pitch (Euler order YXZ) gives the expected east-to-west arc (only if open q3 is approved).
Record each in docs/reference/godot-api-notes.md.

## Ordered tasks
1. Run verify 1-4 (and 5 if needed) via headless spike/readback; record notes.
2. ClockMath refactor: public keyframe blend helpers. Existing sun tests must pass unchanged.
3. ClockTuning env fields + .tres placeholders. Defaults: night sky ~(0.05,0.07,0.15), dawn/dusk sky warm ~(0.95,0.6,0.4), day = current; ambient energy night ~0.15, dawn/dusk ~0.25, day 0.3; night ambient tinted toward night_color so the scene isn't pure black.
4. EnvironmentLighting node; wire into tabing_ilog_test.tscn; extract shared Environment .tres.
5. Sun yaw sweep (approved); a light shadow-softness improvement if verify-api confirms it's cheap under Compatibility (open q2, optional/best-effort).
6. Docs, open questions, status. `bash tools/check_all.sh`.

## Tests
- test_clock_math: keyframe helpers at night/mid-dawn/day/mid-dusk minutes and at window edges; sun_color/sun_energy unchanged (regression).
- test_clock_tuning: new fields load from the .tres.
- test_environment_lighting: build a WorldEnvironment plus Environment in a test, call the handler at 00:00/06:00/12:00/18:00 and check that the colors and energy match ClockMath; null path is a safe no-op.
- Headless load of tabing_ilog_test.tscn under opengl3, with no errors.
- REQUIRED human playtest: use the F1 debug clock jump to step through night, dawn, noon, dusk and night again, and confirm the visual result. Headless runs cannot render pixels (same standard as Step 21A).

## Risks
- Custom shaders (occluder_building.gdshader) may not respond to ambient the same way StandardMaterial3D does, so buildings could stay bright at night. Check this in the playtest.
- Night that is too dark hurts readability of Label3D and the UI-adjacent 3D markers. Ambient must keep a floor.
- Sharing the Environment .tres means future per-district overrides would need `duplicate()`.
- Changing pitch at the horizon can cause shadow acne or very long shadows near sunrise and sunset. This is already present today, but fixing it touches q2.

## Open questions (log in open-questions.md)
1. All new sky and ambient keyframe values are placeholders. Tune them in playtest.
2. Style choices (not defects): keep the current tonemap (Filmic, exposure 0.9) as the base rather than switching to ACES/AgX this pass; apply only a modest day-saturation/warmth nudge consistent with the art bible's "saturated, warm, tropical" direction, and a light shadow-softness improvement if cheap under Compatibility (open q2 of the verify-api list) — exact values are placeholders to tune in playtest, not treated as final art direction.
3. ~~Sun yaw~~ Resolved with the user: add it. `sun_yaw_rise_deg`/`sun_yaw_set_deg` fields, east-to-west sweep alongside the existing pitch.
4. ~~Cheap depth fog or haze~~ Resolved with the user: skip for this pass. Sky color + ambient light only.
5. ~~Glow/bloom~~ Resolved with the user: confirmed out of scope for this pass.

## Follow-up fix (implemented 2026-12-05, from playtest)
User feedback after the pass: "shadow and the sun are not in sync", "night is so dark",
use "the standard day/night cycle lighting of other games". Implemented as planned below; check_all 682/682 (old window-based tests replaced).

Diagnosis (verified):
1. Sun pitch is 90 degrees out of phase (pre-existing Step 4 bug in `ClockMath.sun_angle`).
   A DirectionalLight3D shines along its -Z. Verified headless in Godot 4.7: `rotation_degrees.x`
   -90 shines straight down, 0 shines horizontally, +90 shines straight UP, and yaw then rotates
   the heading (YXZ order). `sun_angle` maps sunrise -> -90 (noon-like, straight down), noon -> 0
   (horizontal, grazing shadows) and 12:00-18:00 -> positive (light from under the ground, so the
   scene goes dark under a daytime sky). The lighting-pass `sun_yaw` holds 180 through the night
   while the pitch keeps rotating, which makes it worse.
2. Night is effectively black. Light and ambient colors are sRGB and Godot converts them to linear,
   so night ambient (0.1,0.12,0.2) x 0.15 comes to about (0.001,0.001,0.004) and moonlight
   (0.1,0.15,0.35) x 0.15 is about as dark. Day ambient (0.5,0.5,0.52) x 0.3 comes to about 0.07
   linear, which also makes day shadows very harsh.
3. The light moves in once-per-game-minute steps (driven by `minute_changed`), so long shadows tick.

Planned fix (the standard model: one sun/moon path drives everything):
- ClockMath: replace `sun_angle`/`sun_yaw`/`sun_color`/`sun_energy`/`keyframe_*`/`_half_lerp` with:
  - `sun_elevation` (0 at sunrise and sunset, `sun_max_elevation_deg` at midday, mirrored below
    the horizon at night) and `moon_elevation` (0 at sunset, `moon_max_elevation_deg` at solar
    midnight).
  - `light_rotation_degrees` (pitch = -elevation, yaw lerps rise to set; the sun by day, the moon
    by night).
  - `light_color`: warm at the horizon, easing to day by `golden_hour_elevation_deg`; moonlight
    color at night.
  - `light_energy`: zero at the horizon, so the sun-to-moon direction swap is invisible. The moon
    fades in as twilight ends.
  - `sky_color`/`ambient_color`/`ambient_energy`, blended by signed sun elevation: warm at the
    horizon, day above `day_sky_elevation_deg`, night below `-twilight_depth_deg`.
  - Every function takes a float minute.
- ClockTuning: remove the four window fields (night_end/day_start/day_end/night_start, used only
  by the lighting code). Add `sun_max_elevation_deg` 62, `moon_max_elevation_deg` 50,
  `horizon_fade_deg` 6, `golden_hour_elevation_deg` 25, `twilight_depth_deg` 12 and
  `day_sky_elevation_deg` 15.
- Yaw: rise -45 / set 105, staged around FollowCamera's fixed 45-degree yaw. The sun then stays on
  the camera's side of the sky, camera-facing walls stay lit, and shadows sweep right, then up,
  then left.
- Placeholder values (sRGB):

  | Field | Night | Dawn/dusk | Day |
  |---|---|---|---|
  | Light color (`night_color` = moon) | (0.7,0.78,1.0) | (1.0,0.62,0.35) | (1.0,0.97,0.92) |
  | Light energy | 0.4 | 0.75 | 1.0 |
  | Sky color | (0.1,0.14,0.28) | (0.96,0.62,0.42) | (0.5294,0.7294,0.8588) (unchanged) |
  | Ambient color | (0.45,0.55,0.85) | (0.9,0.68,0.58) | (0.75,0.8,0.9) |
  | Ambient energy | 0.4 | 0.4 | 0.5 |

- Smooth motion: add `GameClock.get_total_minutes_float()` (`total_minutes` + `_accum_minutes`).
  DayNightLighting and EnvironmentLighting get a public `apply_time(total_minutes: float)` called
  from `_process` instead of `minute_changed`.
- Tests to rewrite or add:
  - test_clock_math (regression: the light never shines upward at any minute; high at noon;
    horizontal at sunrise; moon at midnight; zero energy at the sunset/sunrise handoff; sky and
    ambient day/night/warm endpoints, compared with a tolerance).
  - test_day_night_lighting (the real node's -basis.z points down at noon, 15:00 and midnight).
  - test_environment_lighting (`apply_time`).
  - test_clock_tuning (new fields, plus a "night is not pitch black" floor).
  - test_game_clock (`get_total_minutes_float`).
- Docs: the clock-calendar.md spec card, a godot-api-notes.md entry (the verified light-direction
  fact above) and open-questions.md (mark the Step 4 phase bug resolved, update the placeholders).
  Then `bash tools/check_all.sh` and a human playtest.
