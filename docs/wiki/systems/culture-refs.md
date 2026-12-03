# Spec card: culture-refs

## Purpose
Sprinkle Philippine culture throughout the world so it reads twice: universal/funny to any player (layer one), richer for a Filipino player who can unlock a "Pinoy Note" (layer two). Satire targets power/bureaucracy/situations, never poor people or regions.

## Data files and schema sections
Reference, `/data/culture/refs/<id>.json`, schema at data-templates section 17.1: `id`, `category`, `district_tags`, `layer_one_key`, `pinoy_note_id`, `trigger` (e.g. `{ type: "npc_state_visual", npc, when }`), `discover_on`, `cooldown_min`, `variants`, `sensitivity_review`.
Categories (17.1): `visual_gag`, `ambient_audio`, `sign_comedy`, `mechanic`, `dialogue_gag`, `event_set_piece`, `running_gag`.
Discovery types `discover_on` (17.1): `seen`, `interacted`, `completed`, `overheard`.
Pinoy Note, `/data/culture/notes/<id>.json` (17.2): `id`, `title_key`, `body_key`, `ref_id`, `set`, `rarity`, `unlock_effects`. Notes are one or two short, funny sentences, never a lecture.
Sets, `/data/culture/sets.json` (17.3): 5 sets of `count: 8` (`home_and_family`, `street_and_transport`, `politics_and_power`, `food_and_market`, `belief_and_festival`); `home_and_family` has worked rewards: `at: 4` unlocks `lola_extra_dialogue`, `at: 8` sets `pinoy_home_expert` flag + `add_trust: 3`; other sets' rewards are OPEN.
Mechanic-type refs (17.4, worked examples): `ref_bahala_na` (gamble, `uses_per_day: 1`, weighted outcomes 30/50/20), `ref_mano_po` (`valid_targets: { npc_tag: "elder" }`, +3 relationship), `ref_filipino_time` (`late_start_minutes: { min: 10, max: 90 }`).
Politician-name satire placement, `/data/culture/refs/ref_name_on_everything.json` (17.5): `placements` (object_id + decal), `hidden_set` (`count: 12`), `city_state_link: { var: "corruption_level", scales_density: true }`.

## Rules and numbers
- Layer one is universal (readable from screen alone); layer two is local (Pinoy Note, see systems/kuwaderno.md).
- Guardrails (`.claude/rules/narrative-writing.md`): no real brands/politicians/parties/tragedies — fictional only; aim at power/bureaucracy/situations, not poor people or regions; flag anything questionable in open-questions.md; explain in-world first, notebook second.
- Density targets (17.6): 3-5 references per district, at least one ambient gag, one mechanic, one dialogue gag per district.
- Higher `corruption_level` increases politician-name placement density (section 17.5, see systems/city-state.md).
- Three worked examples to implement end to end: slipper-of-authority (Lola Pacing), Mano Po, politician-name-on-everything.

## Interfaces
- Validator (17.6): every `cultural_ref` has a valid `pinoy_note_id`; every note references a valid ref; per-district coverage checker (TBD, part of data-registry-validator).
- Discovery tracker: list of discovered ref IDs and unlocked note IDs, saved with the game (TBD fields).
- Functions: TBD.

## Required tests
- The three worked examples trigger and unlock their Pinoy Notes.
- Per-district coverage debug tool reports reference counts and flags districts under the 3-5 target.
- Discovery tracker persists across save/load (see systems/save-load.md).
- `ref_bahala_na`'s seeded outcome weights (30/50/20) resolve deterministically from the save.

## Source refs
- docs/design/UGNAYAN_data_templates.md section 17 (17.1-17.6)
- docs/design/UGNAYAN_design_brief.md section 10A
- .claude/rules/narrative-writing.md
