#!/usr/bin/env python3
"""Validates data/*.json: parse errors and duplicate ids within a folder.

TODO: schema and reference checks per docs/design/UGNAYAN_data_templates.md section.
"""
import argparse
import json
import sys
from collections import defaultdict
from pathlib import Path

DATA_DIR = Path("data")
OBJECTS_DIR = DATA_DIR / "objects"
RULES_DIR = DATA_DIR / "rules"
ITEMS_DIR = DATA_DIR / "items"
LOCATIONS_DIR = DATA_DIR / "locations"
NPCS_DIR = DATA_DIR / "npcs"
DIALOGUE_DIR = DATA_DIR / "dialogue"
BARKS_DIR = DATA_DIR / "dialogue" / "barks"
QUESTS_DIR = DATA_DIR / "quests"
CITY_STATE_DIR = DATA_DIR / "city_state"
DEBUG_DIR = DATA_DIR / "debug"
RUMORS_DIR = DATA_DIR / "rumors"
EVENTS_DIR = DATA_DIR / "events"
TUTORIAL_DIR = DATA_DIR / "tutorial"
TEXT_EN_PATH = DATA_DIR / "text" / "en.json"
# Valid rumor `channels` keys (data_templates.md section 14 example: gossip/radio/social_media).
RUMOR_CHANNEL_IDS = {"gossip", "radio", "social_media"}
# The six city variable ids (data_templates.md section 12; systems/city-state.md).
CITY_VAR_IDS = {
    "housing_security", "flood_readiness", "corruption_level",
    "community_cohesion", "economic_health", "information_climate",
}
SNAKE_CASE_RE = __import__("re").compile(r"^[a-z][a-z0-9_]*$")
HHMM_RE = __import__("re").compile(r"^([01][0-9]|2[0-3]):[0-5][0-9]$")
DAY_TYPES = {
    "weekday", "weekend", "payday", "fiesta",
    "typhoon_warning", "typhoon_landfall", "election_week", "brownout",
}
# Effect keys with a live handler in EffectRunnerAutoload (scripts/core/effect_runner.gd).
KNOWN_EFFECT_KEYS = {
    "set_flag", "add_trust", "add_influence", "faction_delta", "city_delta", "give_item", "add_clue",
    "add_debt", "set_promise", "trait_delta", "add_memory", "start_quest", "set_quest_state",
    "relationship_delta", "add_schedule_override", "set_npc_state", "move_npc_home", "spawn_npc",
    "start_rumor", "unlock_service", "play_event",
    # Step 21a: stats/skills/perks effects now live.
    "add_skill_xp", "add_stat", "add_growth_points", "add_perk", "add_title",
}
# Effect keys stubbed in EffectRunnerAutoload.STUBBED_KEYS (duplicated: this validator has no autoload access).
STUBBED_EFFECT_KEYS = {
    "unlock_district", "set_skill_level",
    "start_job", "promote_job", "quit_job", "fire_from_job",
    "add_job_performance", "add_pesos",
}
# Valid `set_npc_state`/`npc_state` lifecycle states (data_templates.md section 1/2).
NPC_STATES = {"active", "hidden", "relocated", "gone"}
# Valid `add_debt` direction/size values (data_templates.md section 1/2).
DEBT_DIRECTIONS = {"owed_to_player", "owed_by_player"}
DEBT_SIZES = {"small", "medium", "large"}
# Quest objective types the data templates (section 5) define.
SCHEMA_OBJECTIVE_TYPES = {
    "go_to", "talk_to", "have_item", "choice", "wait_until", "use_object", "collect_clue", "survive_event", "persuade",
}
# Quest objective types QuestRunner (scripts/quests/quest_runner.gd) actually drives;
# the rest are schema-legal but print a warning, not a validation error.
SUPPORTED_OBJECTIVE_TYPES = {"go_to", "talk_to", "have_item", "choice", "use_object", "wait_until"}


def collect_files(single_file: str | None) -> list[Path]:
    if single_file:
        return [Path(single_file)]
    if not DATA_DIR.exists():
        return []
    return sorted(DATA_DIR.rglob("*.json"))


def load_text_keys() -> set[str]:
    if not TEXT_EN_PATH.exists():
        return set()
    try:
        payload = json.loads(TEXT_EN_PATH.read_text(encoding="utf-8"))
    except json.JSONDecodeError:
        return set()
    if not isinstance(payload, dict):
        return set()
    return set(payload.keys())


def load_need_ids() -> set[str]:
    needs_path = RULES_DIR / "needs.json"
    if not needs_path.exists():
        return set()
    try:
        payload = json.loads(needs_path.read_text(encoding="utf-8"))
    except json.JSONDecodeError:
        return set()
    if not isinstance(payload, dict):
        return set()
    needs = payload.get("needs")
    if not isinstance(needs, list):
        return set()
    return {need.get("id") for need in needs if isinstance(need, dict) and need.get("id")}


def validate_item(path: Path, payload: object, text_keys: set[str], need_ids: set[str]) -> list[str]:
    """Checks data/items/<id>.json against data_templates.md section 10:
    required id/name_key/type/stackable/value_pesos, name_key present in
    data/text/en.json, effects_on_use[].need_delta.need present in needs.json."""
    errors: list[str] = []
    if not isinstance(payload, dict):
        errors.append(f"{path}: item root must be a JSON object")
        return errors
    if not payload.get("id"):
        errors.append(f"{path}: missing required field 'id'")
    name_key = payload.get("name_key")
    if not name_key:
        errors.append(f"{path}: missing required field 'name_key'")
    elif text_keys and name_key not in text_keys:
        errors.append(f"{path}: name_key '{name_key}' not found in {TEXT_EN_PATH}")
    if not payload.get("type"):
        errors.append(f"{path}: missing required field 'type'")
    if not isinstance(payload.get("stackable"), bool):
        errors.append(f"{path}: missing required field 'stackable'")
    if not isinstance(payload.get("value_pesos"), (int, float)):
        errors.append(f"{path}: missing required field 'value_pesos'")
    for i, effect in enumerate(payload.get("effects_on_use", []) or []):
        if not isinstance(effect, dict):
            continue
        need_delta = effect.get("need_delta")
        if isinstance(need_delta, dict) and need_delta.get("need"):
            need_id = need_delta["need"]
            if need_ids and need_id not in need_ids:
                errors.append(f"{path}: effects_on_use[{i}].need_delta.need '{need_id}' not found in needs.json")
    return errors


def validate_locations(path: Path, payload: object, text_keys: set[str]) -> list[str]:
    """Checks data/locations/<district>.json against data_templates.md section 9:
    required locations[].id/name_key/tags/anchors, name_key present in
    data/text/en.json, unique location ids within the file. Does not validate
    `scene` paths (Open Q1: placeholder paths are acceptable)."""
    errors: list[str] = []
    if not isinstance(payload, dict):
        errors.append(f"{path}: location-file root must be a JSON object")
        return errors
    locations = payload.get("locations")
    if not isinstance(locations, list) or len(locations) == 0:
        errors.append(f"{path}: missing or empty required field 'locations'")
        return errors
    seen_ids: set[str] = set()
    for i, location in enumerate(locations):
        if not isinstance(location, dict):
            errors.append(f"{path}: locations[{i}] must be a JSON object")
            continue
        location_id = location.get("id")
        if not location_id:
            errors.append(f"{path}: locations[{i}] missing required field 'id'")
        elif location_id in seen_ids:
            errors.append(f"{path}: duplicate location id '{location_id}'")
        else:
            seen_ids.add(location_id)
        name_key = location.get("name_key")
        if not name_key:
            errors.append(f"{path}: locations[{i}] missing required field 'name_key'")
        elif text_keys and name_key not in text_keys:
            errors.append(f"{path}: locations[{i}] name_key '{name_key}' not found in {TEXT_EN_PATH}")
        if not isinstance(location.get("tags"), list):
            errors.append(f"{path}: locations[{i}] missing required field 'tags'")
        anchors = location.get("anchors")
        if not isinstance(anchors, list):
            errors.append(f"{path}: locations[{i}] missing required field 'anchors'")
        else:
            errors.extend(_validate_anchors(path, i, anchors))
    return errors


def _validate_anchors(path: Path, index: int, anchors: list) -> list[str]:
    """Checks locations[i].anchors (data_templates.md section 9): non-empty,
    each a unique snake_case string."""
    errors: list[str] = []
    if len(anchors) == 0:
        errors.append(f"{path}: locations[{index}] 'anchors' must be a non-empty list")
        return errors
    seen_anchors: set[str] = set()
    for j, anchor in enumerate(anchors):
        if not isinstance(anchor, str) or not SNAKE_CASE_RE.match(anchor):
            errors.append(f"{path}: locations[{index}] anchors[{j}] '{anchor}' is not a snake_case string")
        elif anchor in seen_anchors:
            errors.append(f"{path}: locations[{index}] duplicate anchor '{anchor}'")
        else:
            seen_anchors.add(anchor)
    return errors


def load_location_ids() -> set[str]:
    """Collects every locations[].id across all data/locations/<district>.json files."""
    ids: set[str] = set()
    if not LOCATIONS_DIR.exists():
        return ids
    for path in LOCATIONS_DIR.glob("*.json"):
        try:
            payload = json.loads(path.read_text(encoding="utf-8"))
        except json.JSONDecodeError:
            continue
        if isinstance(payload, dict):
            for location in payload.get("locations", []) or []:
                if isinstance(location, dict) and location.get("id"):
                    ids.add(location["id"])
    return ids


def is_hhmm(value: object, allow_24: bool = False) -> bool:
    """Checks "HH:MM" (00-23:00-59), or "24:00" exactly when allow_24 is true."""
    if not isinstance(value, str):
        return False
    if allow_24 and value == "24:00":
        return True
    return bool(HHMM_RE.match(value))


def validate_blocks(path: Path, field_prefix: str, blocks: object, location_ids: set[str]) -> list[str]:
    """Checks one schedule-block array (schedules[day_type] or an override's
    blocks/add_blocks, data_templates.md section 3): each entry needs from/to
    (HH:MM, "to" may be "24:00"), a location present in data/locations, and a
    snake_case activity."""
    errors: list[str] = []
    if not isinstance(blocks, list):
        errors.append(f"{path}: {field_prefix} must be a list")
        return errors
    for i, block in enumerate(blocks):
        if not isinstance(block, dict):
            errors.append(f"{path}: {field_prefix}[{i}] must be an object")
            continue
        for field in ("from", "to", "location", "activity"):
            if not block.get(field):
                errors.append(f"{path}: {field_prefix}[{i}] missing required field '{field}'")
        if block.get("from") and not is_hhmm(block["from"]):
            errors.append(f"{path}: {field_prefix}[{i}].from '{block['from']}' is not HH:MM")
        if block.get("to") and not is_hhmm(block["to"], allow_24=True):
            errors.append(f"{path}: {field_prefix}[{i}].to '{block['to']}' is not HH:MM (or 24:00)")
        location = block.get("location")
        if location and location_ids and location not in location_ids:
            errors.append(f"{path}: {field_prefix}[{i}].location '{location}' not found in locations")
        activity = block.get("activity")
        if activity and (not isinstance(activity, str) or not SNAKE_CASE_RE.match(activity)):
            errors.append(f"{path}: {field_prefix}[{i}].activity '{activity}' is not snake_case")
    return errors


def validate_overrides(path: Path, overrides: object, location_ids: set[str]) -> list[str]:
    """Checks one NPC's schedule_overrides array (data_templates.md section 3):
    id unique within the array, int priority, exactly one of add_blocks /
    (replace_day_type + blocks), and add_blocks entries each have a day_type."""
    errors: list[str] = []
    if not isinstance(overrides, list):
        errors.append(f"{path}: schedule_overrides must be a list")
        return errors
    seen_ids: set[str] = set()
    for i, override in enumerate(overrides):
        if not isinstance(override, dict):
            errors.append(f"{path}: schedule_overrides[{i}] must be an object")
            continue
        override_id = override.get("id")
        if not override_id:
            errors.append(f"{path}: schedule_overrides[{i}] missing required field 'id'")
        elif override_id in seen_ids:
            errors.append(f"{path}: duplicate schedule_overrides id '{override_id}'")
        else:
            seen_ids.add(override_id)
        if not isinstance(override.get("priority"), (int, float)):
            errors.append(f"{path}: schedule_overrides[{i}] missing required field 'priority'")
        has_add = "add_blocks" in override
        has_replace = "replace_day_type" in override and "blocks" in override
        if has_add == has_replace:
            errors.append(
                f"{path}: schedule_overrides[{i}] must have exactly one of add_blocks or (replace_day_type + blocks)"
            )
        if has_add:
            add_blocks = override.get("add_blocks", []) or []
            for j, add_block in enumerate(add_blocks):
                if isinstance(add_block, dict) and not add_block.get("day_type"):
                    errors.append(f"{path}: schedule_overrides[{i}].add_blocks[{j}] missing required field 'day_type'")
            errors.extend(validate_blocks(path, f"schedule_overrides[{i}].add_blocks", add_blocks, location_ids))
        if has_replace:
            if override.get("replace_day_type") not in DAY_TYPES:
                errors.append(
                    f"{path}: schedule_overrides[{i}].replace_day_type "
                    f"'{override.get('replace_day_type')}' is not a known day type"
                )
            errors.extend(validate_blocks(path, f"schedule_overrides[{i}].blocks", override.get("blocks", []) or [], location_ids))
    return errors


def validate_life_events(path: Path, payload: dict, text_keys: set[str], npc_ids: set[str], trait_ids: set[str]) -> list[str]:
    """Checks an NPC's `life_events` field (data_templates.md section 3): each
    entry has a unique-per-npc id, and effects[]/return_effects[] (if present)
    are valid effects arrays."""
    errors: list[str] = []
    life_events = payload.get("life_events")
    if not isinstance(life_events, list):
        return errors
    seen_ids: set[str] = set()
    for event in life_events:
        if not isinstance(event, dict):
            errors.append(f"{path}: life_events entry must be an object")
            continue
        event_id = event.get("id")
        if not event_id:
            errors.append(f"{path}: life_events missing required field 'id'")
            event_id = ""
        elif event_id in seen_ids:
            errors.append(f"{path}: life_events duplicate event id '{event_id}'")
        else:
            seen_ids.add(event_id)
        if isinstance(event.get("effects"), list):
            errors.extend(validate_effects_array(path, f"life_events.{event_id}.effects", event["effects"], text_keys, npc_ids, trait_ids))
        if isinstance(event.get("return_effects"), list):
            errors.extend(
                validate_effects_array(path, f"life_events.{event_id}.return_effects", event["return_effects"], text_keys, npc_ids, trait_ids)
            )
    return errors


def validate_vacancy_fields(path: Path, payload: dict, npc_ids: set[str]) -> list[str]:
    """Checks an NPC's `replacement_pool` field (data_templates.md section 3):
    entries present in data/npcs."""
    errors: list[str] = []
    for replacement in payload.get("replacement_pool", []) or []:
        if npc_ids and replacement not in npc_ids:
            errors.append(f"{path}: replacement_pool '{replacement}' not found in npcs")
    return errors


def validate_npc_discovery_fields(
    path: Path, payload: dict, location_ids: set[str], quest_ids: set[str]
) -> list[str]:
    """Checks an NPC's `discovery`/`unlock_on_favor`/`services` fields
    (data_templates.md section 3.1): discovery.locations present in
    data/locations; unlock_on_favor.quest present in data/quests;
    services[].id unique per npc and stops[] present in data/locations."""
    errors: list[str] = []
    discovery = payload.get("discovery")
    if isinstance(discovery, dict):
        for location in discovery.get("locations", []) or []:
            if location_ids and location not in location_ids:
                errors.append(f"{path}: discovery.locations '{location}' not found in locations")
    unlock_on_favor = payload.get("unlock_on_favor")
    if isinstance(unlock_on_favor, dict):
        quest_id = unlock_on_favor.get("quest")
        if quest_id and quest_ids and quest_id not in quest_ids:
            errors.append(f"{path}: unlock_on_favor.quest '{quest_id}' not found in quests")
    services = payload.get("services")
    if isinstance(services, list):
        seen_ids: set[str] = set()
        for service in services:
            if not isinstance(service, dict):
                errors.append(f"{path}: services entry must be an object")
                continue
            service_id = service.get("id")
            if not service_id:
                errors.append(f"{path}: services missing required field 'id'")
                service_id = ""
            elif service_id in seen_ids:
                errors.append(f"{path}: duplicate service id '{service_id}'")
            else:
                seen_ids.add(service_id)
            for stop in service.get("stops", []) or []:
                if location_ids and stop not in location_ids:
                    errors.append(f"{path}: services.{service_id}.stops '{stop}' not found in locations")
    return errors


def validate_rumor(path: Path, payload: object, text_keys: set[str], npc_ids: set[str], trait_ids: set[str]) -> list[str]:
    """Checks data/rumors/<id>.json (data_templates.md section 14): required
    text_key (resolving), spread_rate a number, channels keys a subset of
    RUMOR_CHANNEL_IDS with numeric weights, effects_when_believed a valid
    effects array, can_be_corrected_by (if present) an array."""
    errors: list[str] = []
    if not isinstance(payload, dict):
        errors.append(f"{path}: root must be a JSON object")
        return errors
    text_key = payload.get("text_key")
    if not text_key:
        errors.append(f"{path}: missing required field 'text_key'")
    elif text_keys and text_key not in text_keys:
        errors.append(f"{path}: text_key '{text_key}' not found in {TEXT_EN_PATH}")
    spread_rate = payload.get("spread_rate")
    if not isinstance(spread_rate, (int, float)) or isinstance(spread_rate, bool):
        errors.append(f"{path}: spread_rate missing or not a number")
    channels = payload.get("channels")
    if not isinstance(channels, dict) or len(channels) == 0:
        errors.append(f"{path}: missing or empty required field 'channels'")
    else:
        for channel_id, weight in channels.items():
            if channel_id not in RUMOR_CHANNEL_IDS:
                errors.append(f"{path}: channels '{channel_id}' is not one of {sorted(RUMOR_CHANNEL_IDS)}")
            if not isinstance(weight, (int, float)) or isinstance(weight, bool):
                errors.append(f"{path}: channels.{channel_id} must be a number")
    effects_when_believed = payload.get("effects_when_believed")
    if not isinstance(effects_when_believed, list):
        errors.append(f"{path}: missing required field 'effects_when_believed' (array)")
    else:
        errors.extend(validate_effects_array(path, "effects_when_believed", effects_when_believed, text_keys, npc_ids, trait_ids))
    can_be_corrected_by = payload.get("can_be_corrected_by")
    if can_be_corrected_by is not None and not isinstance(can_be_corrected_by, list):
        errors.append(f"{path}: can_be_corrected_by must be an array")
    return errors


def validate_event(
    path: Path, payload: object, text_keys: set[str], npc_ids: set[str], location_ids: set[str], trait_ids: set[str]
) -> list[str]:
    """Checks data/events/<id>.json (data_templates.md section 13;
    systems/scripted-events.md): id matches the filename and is snake_case,
    type == 'scripted_event', location present in data/locations, time a
    valid HH:MM, participants a non-empty array present in data/npcs,
    outcomes a non-empty array whose last entry's `when` is empty/missing
    (the catch-all default) with known effects[], and trigger's `check`s
    carry fail_forward."""
    errors: list[str] = []
    if not isinstance(payload, dict):
        errors.append(f"{path}: root must be a JSON object")
        return errors
    event_id = payload.get("id")
    if not event_id:
        errors.append(f"{path}: missing required field 'id'")
    else:
        if event_id != path.stem:
            errors.append(f"{path}: id '{event_id}' does not match filename '{path.stem}'")
        if not SNAKE_CASE_RE.match(event_id):
            errors.append(f"{path}: id '{event_id}' is not snake_case")
    if payload.get("type") != "scripted_event":
        errors.append(f"{path}: type must be 'scripted_event'")
    location = payload.get("location")
    if not location:
        errors.append(f"{path}: missing required field 'location'")
    elif location_ids and location not in location_ids:
        errors.append(f"{path}: location '{location}' not found in locations")
    time_value = payload.get("time")
    if not is_hhmm(time_value):
        errors.append(f"{path}: time '{time_value}' is not HH:MM")
    participants = payload.get("participants")
    if not isinstance(participants, list) or len(participants) == 0:
        errors.append(f"{path}: missing or empty required field 'participants'")
    else:
        for participant in participants:
            if npc_ids and participant not in npc_ids:
                errors.append(f"{path}: participants '{participant}' not found in npcs")
    outcomes = payload.get("outcomes")
    if not isinstance(outcomes, list) or len(outcomes) == 0:
        errors.append(f"{path}: missing or empty required field 'outcomes'")
    else:
        last_outcome = outcomes[-1]
        last_when = last_outcome.get("when") if isinstance(last_outcome, dict) else None
        if last_when not in (None, {}):
            errors.append(f"{path}: outcomes[-1].when must be empty (the catch-all default)")
        for i, outcome in enumerate(outcomes):
            if not isinstance(outcome, dict):
                errors.append(f"{path}: outcomes[{i}] must be an object")
                continue
            if not outcome.get("id"):
                errors.append(f"{path}: outcomes[{i}] missing required field 'id'")
            effects = outcome.get("effects")
            if not isinstance(effects, list):
                errors.append(f"{path}: outcomes[{i}].effects missing required field (array)")
            else:
                errors.extend(
                    validate_effects_array(path, f"outcomes[{i}].effects", effects, text_keys, npc_ids, trait_ids, location_ids)
                )
    errors.extend(validate_check_fail_forward(path, "trigger", payload.get("trigger")))
    return errors


def validate_npc(
    path: Path,
    payload: object,
    text_keys: set[str],
    location_ids: set[str],
    trait_ids: set[str],
    npc_ids: set[str],
    quest_ids: set[str] | None = None,
) -> list[str]:
    """Checks data/npcs/<id>.json against data_templates.md section 3: id
    matches the filename and is snake_case, required display_name/tier/
    faction/home_location (home_location must be a known location),
    traits/trait_limits (see validate_npc_traits), schedules keyed by a known
    day type with valid blocks, schedule_overrides (see validate_overrides),
    starting_state (if present, one of NPC_STATES), absence_bark_key (if
    present, present in data/text/en.json), life_events (see
    validate_life_events) and replacement_pool (see validate_vacancy_fields)."""
    errors: list[str] = []
    if not isinstance(payload, dict):
        errors.append(f"{path}: npc root must be a JSON object")
        return errors
    npc_id = payload.get("id")
    if not npc_id:
        errors.append(f"{path}: missing required field 'id'")
    else:
        if npc_id != path.stem:
            errors.append(f"{path}: id '{npc_id}' does not match filename '{path.stem}'")
        if not SNAKE_CASE_RE.match(npc_id):
            errors.append(f"{path}: id '{npc_id}' is not snake_case")
    for field in ("display_name", "tier", "faction", "home_location"):
        if not payload.get(field):
            errors.append(f"{path}: missing required field '{field}'")
    home_location = payload.get("home_location")
    if home_location and location_ids and home_location not in location_ids:
        errors.append(f"{path}: home_location '{home_location}' not found in locations")
    errors.extend(validate_npc_traits(path, payload, trait_ids))
    schedules = payload.get("schedules")
    if schedules is not None:
        if not isinstance(schedules, dict):
            errors.append(f"{path}: schedules must be an object")
        else:
            for day_type, blocks in schedules.items():
                if day_type not in DAY_TYPES:
                    errors.append(f"{path}: schedules key '{day_type}' is not a known day type")
                errors.extend(validate_blocks(path, f"schedules.{day_type}", blocks, location_ids))
    overrides = payload.get("schedule_overrides")
    if overrides is not None:
        errors.extend(validate_overrides(path, overrides, location_ids))
    starting_state = payload.get("starting_state")
    if starting_state is not None and starting_state not in NPC_STATES:
        errors.append(f"{path}: starting_state '{starting_state}' is not one of {sorted(NPC_STATES)}")
    absence_bark_key = payload.get("absence_bark_key")
    if absence_bark_key and text_keys and absence_bark_key not in text_keys:
        errors.append(f"{path}: absence_bark_key '{absence_bark_key}' not found in {TEXT_EN_PATH}")
    errors.extend(validate_life_events(path, payload, text_keys, npc_ids, trait_ids))
    errors.extend(validate_vacancy_fields(path, payload, npc_ids))
    errors.extend(validate_npc_discovery_fields(path, payload, location_ids, quest_ids or set()))
    return errors


def load_npc_ids() -> set[str]:
    """Collects every data/npcs/<id>.json id (falls back to filename stem)."""
    ids: set[str] = set()
    if not NPCS_DIR.exists():
        return ids
    for path in NPCS_DIR.glob("*.json"):
        try:
            payload = json.loads(path.read_text(encoding="utf-8"))
        except json.JSONDecodeError:
            continue
        if isinstance(payload, dict):
            ids.add(payload.get("id") or path.stem)
    return ids


def load_npc_memory_tags() -> dict[str, set[str]]:
    """Maps every NPC id to its declared `memory_tags` (data_templates.md section 3)."""
    tags_by_npc: dict[str, set[str]] = {}
    if not NPCS_DIR.exists():
        return tags_by_npc
    for path in NPCS_DIR.glob("*.json"):
        try:
            payload = json.loads(path.read_text(encoding="utf-8"))
        except json.JSONDecodeError:
            continue
        if isinstance(payload, dict):
            npc_id = payload.get("id") or path.stem
            tags = payload.get("memory_tags")
            tags_by_npc[npc_id] = set(tags) if isinstance(tags, list) else set()
    return tags_by_npc


def load_trait_ids() -> set[str]:
    """Collects every data/rules/traits.json traits[].id (data_templates.md section 4)."""
    traits_path = RULES_DIR / "traits.json"
    if not traits_path.exists():
        return set()
    try:
        payload = json.loads(traits_path.read_text(encoding="utf-8"))
    except json.JSONDecodeError:
        return set()
    if not isinstance(payload, dict):
        return set()
    traits = payload.get("traits")
    if not isinstance(traits, list):
        return set()
    return {t.get("id") for t in traits if isinstance(t, dict) and t.get("id")}


def validate_traits_rules(path: Path, payload: object, trait_ids: set[str]) -> list[str]:
    """Checks data/rules/traits.json (data_templates.md section 4): traits[].id
    unique, effects[].trait refs a known trait id, effects[].gte in 0..1."""
    errors: list[str] = []
    if not isinstance(payload, dict):
        errors.append(f"{path}: root must be a JSON object")
        return errors
    traits = payload.get("traits")
    if not isinstance(traits, list) or len(traits) == 0:
        errors.append(f"{path}: traits: missing or empty required field")
    else:
        seen: set[str] = set()
        for t in traits:
            if not isinstance(t, dict):
                continue
            tid = t.get("id")
            if not tid:
                errors.append(f"{path}: traits: missing required field 'id'")
            elif tid in seen:
                errors.append(f"{path}: traits: duplicate trait id '{tid}'")
            else:
                seen.add(tid)
    for e in payload.get("effects", []) or []:
        if not isinstance(e, dict):
            continue
        trait_id = e.get("trait")
        if trait_ids and trait_id not in trait_ids:
            errors.append(f"{path}: effects: trait '{trait_id}' not found in traits")
        gte = e.get("gte")
        if not isinstance(gte, (int, float)) or isinstance(gte, bool) or not (0.0 <= gte <= 1.0):
            errors.append(f"{path}: effects: gte '{gte}' must be in 0..1")
    return errors


def validate_npc_traits(path: Path, payload: dict, trait_ids: set[str]) -> list[str]:
    """Checks an NPC's `traits` field (data_templates.md section 3): each key a
    known trait id, each value within `trait_limits` (default 0.0..1.0)."""
    errors: list[str] = []
    traits_field = payload.get("traits")
    if not isinstance(traits_field, dict):
        return errors
    limits = payload.get("trait_limits") if isinstance(payload.get("trait_limits"), dict) else {}
    min_value = limits.get("min", 0.0)
    max_value = limits.get("max", 1.0)
    for trait_id, value in traits_field.items():
        if trait_ids and trait_id not in trait_ids:
            errors.append(f"{path}: traits: unknown trait '{trait_id}'")
        if not isinstance(value, (int, float)) or isinstance(value, bool) or not (min_value <= value <= max_value):
            errors.append(f"{path}: traits.{trait_id} value must be in {min_value}..{max_value}")
    return errors


def validate_condition_trait_refs(
    path: Path, field_prefix: str, cond: object, npc_ids: set[str], trait_ids: set[str], npc_memory_tags: dict[str, set[str]]
) -> list[str]:
    """Checks `npc_trait`/`memory` condition references recursively through
    all/any/not combinators: npc present in data/npcs, trait a known trait id,
    memory tag declared in that npc's `memory_tags`."""
    errors: list[str] = []
    if cond is None:
        return errors
    if isinstance(cond, list):
        for entry in cond:
            errors.extend(validate_condition_trait_refs(path, field_prefix, entry, npc_ids, trait_ids, npc_memory_tags))
        return errors
    if not isinstance(cond, dict):
        return errors
    for key, value in cond.items():
        if key in ("all", "any", "not"):
            errors.extend(validate_condition_trait_refs(path, field_prefix, value, npc_ids, trait_ids, npc_memory_tags))
        elif key == "npc_trait" and isinstance(value, dict):
            npc = value.get("npc")
            if npc_ids and npc not in npc_ids:
                errors.append(f"{path}: {field_prefix}.npc_trait.npc '{npc}' not found in npcs")
            trait_id = value.get("trait")
            if trait_ids and trait_id not in trait_ids:
                errors.append(f"{path}: {field_prefix}.npc_trait.trait '{trait_id}' not found in traits")
        elif key == "memory" and isinstance(value, dict):
            npc = value.get("npc")
            tag = value.get("tag")
            if npc_ids and npc not in npc_ids:
                errors.append(f"{path}: {field_prefix}.memory.npc '{npc}' not found in npcs")
            elif npc in npc_memory_tags and tag not in npc_memory_tags[npc]:
                errors.append(f"{path}: {field_prefix}.memory.tag '{tag}' not declared in npc '{npc}' memory_tags")
    return errors


def validate_trait_delta_payload(path: Path, field_prefix: str, payload: object, npc_ids: set[str], trait_ids: set[str]) -> list[str]:
    """Checks a `trait_delta` effect payload: npc present in data/npcs, trait a known trait id."""
    errors: list[str] = []
    if not isinstance(payload, dict):
        errors.append(f"{path}: {field_prefix} must be an object")
        return errors
    npc = payload.get("npc")
    if not npc:
        errors.append(f"{path}: {field_prefix}.npc missing required field")
    elif npc_ids and npc not in npc_ids:
        errors.append(f"{path}: {field_prefix}.npc '{npc}' not found in npcs")
    trait_id = payload.get("trait")
    if not trait_id:
        errors.append(f"{path}: {field_prefix}.trait missing required field")
    elif trait_ids and trait_id not in trait_ids:
        errors.append(f"{path}: {field_prefix}.trait '{trait_id}' not found in traits")
    return errors


def validate_add_memory_payload(
    path: Path, field_prefix: str, payload: object, npc_ids: set[str], npc_memory_tags: dict[str, set[str]]
) -> list[str]:
    """Checks an `add_memory` effect payload (data_templates.md section 18.4):
    npc present in data/npcs, tag declared in that npc's `memory_tags`."""
    errors: list[str] = []
    if not isinstance(payload, dict):
        errors.append(f"{path}: {field_prefix} must be an object")
        return errors
    npc = payload.get("npc")
    if not npc:
        errors.append(f"{path}: {field_prefix}.npc missing required field")
    elif npc_ids and npc not in npc_ids:
        errors.append(f"{path}: {field_prefix}.npc '{npc}' not found in npcs")
    tag = payload.get("tag")
    if not tag:
        errors.append(f"{path}: {field_prefix}.tag missing required field")
    elif npc in npc_memory_tags and tag not in npc_memory_tags.get(npc, set()):
        errors.append(f"{path}: {field_prefix}.tag '{tag}' not declared in npc '{npc}' memory_tags")
    return errors


def validate_dialogue_branch(
    path: Path,
    field_prefix: str,
    branch: object,
    nodes: dict,
    text_keys: set[str],
    npc_ids: set[str],
    is_variant: bool,
    trait_ids: set[str] | None = None,
    npc_memory_tags: dict[str, set[str]] | None = None,
) -> list[str]:
    """Checks one node/variant branch (data_templates.md section 7): required
    text_key (must resolve), and either a non-empty choices[] (node-only) or
    exactly one of next (must resolve in nodes)/end."""
    trait_ids = trait_ids if trait_ids is not None else set()
    npc_memory_tags = npc_memory_tags if npc_memory_tags is not None else {}
    errors: list[str] = []
    if not isinstance(branch, dict):
        errors.append(f"{path}: {field_prefix} must be an object")
        return errors
    text_key = branch.get("text_key")
    if not text_key:
        errors.append(f"{path}: {field_prefix}.text_key missing required field")
    elif text_keys and text_key not in text_keys:
        errors.append(f"{path}: {field_prefix}.text_key '{text_key}' not found in {TEXT_EN_PATH}")
    if "speaker" in branch:
        speaker_override = branch["speaker"]
        if not isinstance(speaker_override, str):
            errors.append(f"{path}: {field_prefix}.speaker must be a String")
        elif speaker_override != "narrator" and npc_ids and speaker_override not in npc_ids:
            errors.append(f"{path}: {field_prefix}.speaker '{speaker_override}' not found in npcs")
    choices = branch.get("choices")
    has_choices = isinstance(choices, list) and len(choices) > 0
    if not is_variant and has_choices:
        for i, choice in enumerate(choices):
            errors.extend(
                validate_dialogue_choice(
                    path, f"{field_prefix}.choices[{i}]", choice, nodes, text_keys, npc_ids, trait_ids, npc_memory_tags
                )
            )
        return errors
    has_next = "next" in branch
    has_end = bool(branch.get("end", False))
    if has_next == has_end:
        errors.append(f"{path}: {field_prefix} must have exactly one of next or end")
    elif has_next and branch.get("next") not in nodes:
        errors.append(f"{path}: {field_prefix}.next '{branch.get('next')}' not found in nodes")
    return errors


def validate_add_debt_payload(path: Path, field_prefix: str, payload: object, text_keys: set[str], npc_ids: set[str]) -> list[str]:
    """Checks an `add_debt` effect payload (data_templates.md section 1/2):
    direction in DEBT_DIRECTIONS, npc present in data/npcs, size in DEBT_SIZES,
    note_key (if present) present in data/text/en.json."""
    errors: list[str] = []
    if not isinstance(payload, dict):
        errors.append(f"{path}: {field_prefix} must be an object")
        return errors
    direction = payload.get("direction")
    if direction not in DEBT_DIRECTIONS:
        errors.append(f"{path}: {field_prefix}.direction '{direction}' is not one of {sorted(DEBT_DIRECTIONS)}")
    npc = payload.get("npc")
    if not npc:
        errors.append(f"{path}: {field_prefix}.npc missing required field")
    elif npc_ids and npc not in npc_ids:
        errors.append(f"{path}: {field_prefix}.npc '{npc}' not found in npcs")
    size = payload.get("size")
    if size not in DEBT_SIZES:
        errors.append(f"{path}: {field_prefix}.size '{size}' is not one of {sorted(DEBT_SIZES)}")
    note_key = payload.get("note_key")
    if note_key and text_keys and note_key not in text_keys:
        errors.append(f"{path}: {field_prefix}.note_key '{note_key}' not found in {TEXT_EN_PATH}")
    return errors


def validate_dialogue_choice(
    path: Path,
    field_prefix: str,
    choice: object,
    nodes: dict,
    text_keys: set[str],
    npc_ids: set[str],
    trait_ids: set[str],
    npc_memory_tags: dict[str, set[str]],
) -> list[str]:
    """Checks one choice (data_templates.md section 7): required text_key
    (must resolve), exactly one of next (must resolve in nodes)/end, and every
    effects[] key is known or stubbed (add_debt/trait_delta/add_memory
    payloads checked further)."""
    errors: list[str] = []
    if not isinstance(choice, dict):
        errors.append(f"{path}: {field_prefix} must be an object")
        return errors
    text_key = choice.get("text_key")
    if not text_key:
        errors.append(f"{path}: {field_prefix}.text_key missing required field")
    elif text_keys and text_key not in text_keys:
        errors.append(f"{path}: {field_prefix}.text_key '{text_key}' not found in {TEXT_EN_PATH}")
    has_next = "next" in choice
    has_end = bool(choice.get("end", False))
    if has_next == has_end:
        errors.append(f"{path}: {field_prefix} must have exactly one of next or end")
    elif has_next and choice.get("next") not in nodes:
        errors.append(f"{path}: {field_prefix}.next '{choice.get('next')}' not found in nodes")
    for effect in choice.get("effects", []) or []:
        if not isinstance(effect, dict) or not effect:
            continue
        key = next(iter(effect.keys()))
        if key not in KNOWN_EFFECT_KEYS and key not in STUBBED_EFFECT_KEYS:
            errors.append(f"{path}: {field_prefix}.effects unknown effect key '{key}'")
        if key == "add_debt":
            errors.extend(validate_add_debt_payload(path, f"{field_prefix}.effects.add_debt", effect["add_debt"], text_keys, npc_ids))
        if key == "trait_delta":
            errors.extend(
                validate_trait_delta_payload(path, f"{field_prefix}.effects.trait_delta", effect["trait_delta"], npc_ids, trait_ids)
            )
        if key == "add_memory":
            errors.extend(
                validate_add_memory_payload(path, f"{field_prefix}.effects.add_memory", effect["add_memory"], npc_ids, npc_memory_tags)
            )
        if key == "set_npc_state":
            errors.extend(validate_set_npc_state_payload(path, f"{field_prefix}.effects.set_npc_state", effect["set_npc_state"], npc_ids))
        if key == "move_npc_home":
            errors.extend(
                validate_move_npc_home_payload(path, f"{field_prefix}.effects.move_npc_home", effect["move_npc_home"], npc_ids, set())
            )
        if key == "spawn_npc":
            spawn_target = effect["spawn_npc"]
            if npc_ids and spawn_target not in npc_ids:
                errors.append(f"{path}: {field_prefix}.effects.spawn_npc '{spawn_target}' not found in npcs")
    return errors


def validate_dialogue(
    path: Path, payload: object, text_keys: set[str], npc_ids: set[str], trait_ids: set[str], npc_memory_tags: dict[str, set[str]]
) -> list[str]:
    """Checks data/dialogue/<id>.json against data_templates.md section 7: id
    matches the filename and is snake_case, speaker present in data/npcs,
    start resolves in nodes, and every node (plain or variants[]) via
    validate_dialogue_branch."""
    errors: list[str] = []
    if not isinstance(payload, dict):
        errors.append(f"{path}: dialogue root must be a JSON object")
        return errors
    dialogue_id = payload.get("id")
    if not dialogue_id:
        errors.append(f"{path}: missing required field 'id'")
    else:
        if dialogue_id != path.stem:
            errors.append(f"{path}: id '{dialogue_id}' does not match filename '{path.stem}'")
        if not SNAKE_CASE_RE.match(dialogue_id):
            errors.append(f"{path}: id '{dialogue_id}' is not snake_case")
    speaker = payload.get("speaker")
    if not speaker:
        errors.append(f"{path}: missing required field 'speaker'")
    elif npc_ids and speaker not in npc_ids:
        errors.append(f"{path}: speaker '{speaker}' not found in npcs")
    nodes = payload.get("nodes")
    if not isinstance(nodes, dict) or len(nodes) == 0:
        errors.append(f"{path}: missing or empty required field 'nodes'")
        return errors
    start = payload.get("start")
    if not start:
        errors.append(f"{path}: missing required field 'start'")
    elif start not in nodes:
        errors.append(f"{path}: start '{start}' not found in nodes")
    for node_id, node in nodes.items():
        if not isinstance(node, dict):
            errors.append(f"{path}: nodes.{node_id} must be an object")
            continue
        if "variants" in node:
            variants = node["variants"]
            if not isinstance(variants, list) or len(variants) == 0:
                errors.append(f"{path}: nodes.{node_id}.variants must be a non-empty array")
                continue
            for i, variant in enumerate(variants):
                if isinstance(variant, dict) and "when" in variant:
                    errors.extend(
                        validate_condition_trait_refs(
                            path, f"nodes.{node_id}.variants[{i}].when", variant["when"], npc_ids, trait_ids, npc_memory_tags
                        )
                    )
                errors.extend(
                    validate_dialogue_branch(
                        path, f"nodes.{node_id}.variants[{i}]", variant, nodes, text_keys, npc_ids, True, trait_ids, npc_memory_tags
                    )
                )
        else:
            errors.extend(
                validate_dialogue_branch(
                    path, f"nodes.{node_id}", node, nodes, text_keys, npc_ids, False, trait_ids, npc_memory_tags
                )
            )
    return errors


def validate_barks(path: Path, payload: object, text_keys: set[str], npc_ids: set[str]) -> list[str]:
    """Checks data/dialogue/barks/<npc>.json against data_templates.md section
    7: npc present in data/npcs, each barks[] entry has a positive int
    cooldown_min and non-empty lines[] whose keys all resolve in en.json."""
    errors: list[str] = []
    if not isinstance(payload, dict):
        errors.append(f"{path}: barks root must be a JSON object")
        return errors
    npc = payload.get("npc")
    if not npc:
        errors.append(f"{path}: missing required field 'npc'")
    elif npc_ids and npc not in npc_ids:
        errors.append(f"{path}: npc '{npc}' not found in npcs")
    barks = payload.get("barks")
    if not isinstance(barks, list) or len(barks) == 0:
        errors.append(f"{path}: missing or empty required field 'barks'")
        return errors
    for i, entry in enumerate(barks):
        if not isinstance(entry, dict):
            errors.append(f"{path}: barks[{i}] must be an object")
            continue
        cooldown = entry.get("cooldown_min")
        if not isinstance(cooldown, (int, float)) or isinstance(cooldown, bool) or int(cooldown) <= 0:
            errors.append(f"{path}: barks[{i}].cooldown_min must be a positive int")
        lines = entry.get("lines")
        if not isinstance(lines, list) or len(lines) == 0:
            errors.append(f"{path}: barks[{i}].lines missing or empty required field")
        else:
            for j, line_key in enumerate(lines):
                if text_keys and line_key not in text_keys:
                    errors.append(f"{path}: barks[{i}].lines[{j}] '{line_key}' not found in {TEXT_EN_PATH}")
    return errors


def validate_object(path: Path, payload: object, text_keys: set[str]) -> list[str]:
    """Checks an interactable object file against data_templates.md section 11:
    required id/name_key/actions[].id/label_key/duration_min, label_key present
    in data/text/en.json."""
    errors: list[str] = []
    if not isinstance(payload, dict):
        errors.append(f"{path}: object root must be a JSON object")
        return errors
    if not payload.get("id"):
        errors.append(f"{path}: missing required field 'id'")
    if not payload.get("name_key"):
        errors.append(f"{path}: missing required field 'name_key'")
    actions = payload.get("actions")
    if not isinstance(actions, list) or len(actions) == 0:
        errors.append(f"{path}: missing or empty required field 'actions'")
        return errors
    for i, action in enumerate(actions):
        if not isinstance(action, dict):
            errors.append(f"{path}: actions[{i}] must be a JSON object")
            continue
        if not action.get("id"):
            errors.append(f"{path}: actions[{i}] missing required field 'id'")
        label_key = action.get("label_key")
        if not label_key:
            errors.append(f"{path}: actions[{i}] missing required field 'label_key'")
        elif text_keys and label_key not in text_keys:
            errors.append(f"{path}: actions[{i}] label_key '{label_key}' not found in {TEXT_EN_PATH}")
        if "duration_min" not in action:
            errors.append(f"{path}: actions[{i}] missing required field 'duration_min'")
        skill_xp = action.get("skill_xp")
        if skill_xp is not None:
            if not isinstance(skill_xp, dict):
                errors.append(f"{path}: actions[{i}] skill_xp must be a JSON object")
            else:
                for sk, amt in skill_xp.items():
                    if not isinstance(amt, (int, float)):
                        errors.append(f"{path}: actions[{i}] skill_xp['{sk}'] must be numeric")
    return errors


def validate_needs(path: Path, payload: object) -> list[str]:
    """Checks data/rules/needs.json against data_templates.md section 11: unique
    snake_case ids, start/critical in 0..100, decay_per_hour >= 0."""
    errors: list[str] = []
    if not isinstance(payload, dict):
        errors.append(f"{path}: root must be a JSON object")
        return errors
    needs = payload.get("needs")
    if not isinstance(needs, list) or len(needs) == 0:
        errors.append(f"{path}: missing or empty required field 'needs'")
        return errors
    seen_ids: set[str] = set()
    for i, need in enumerate(needs):
        if not isinstance(need, dict):
            errors.append(f"{path}: needs[{i}] must be a JSON object")
            continue
        need_id = need.get("id")
        if not need_id or not isinstance(need_id, str):
            errors.append(f"{path}: needs[{i}] missing required field 'id'")
        elif not SNAKE_CASE_RE.match(need_id):
            errors.append(f"{path}: needs[{i}] id '{need_id}' is not snake_case")
        elif need_id in seen_ids:
            errors.append(f"{path}: duplicate need id '{need_id}'")
        else:
            seen_ids.add(need_id)
        for field in ("start", "critical"):
            value = need.get(field)
            if not isinstance(value, (int, float)) or not (0 <= value <= 100):
                errors.append(f"{path}: needs[{i}] field '{field}' must be a number in 0..100")
        decay = need.get("decay_per_hour")
        if not isinstance(decay, (int, float)) or decay < 0:
            errors.append(f"{path}: needs[{i}] field 'decay_per_hour' must be a number >= 0")
    return errors


def validate_debt_sizes(path: Path, payload: object) -> list[str]:
    """Checks data/rules/debt_sizes.json: small/medium/large each present and a positive int."""
    errors: list[str] = []
    if not isinstance(payload, dict):
        errors.append(f"{path}: root must be a JSON object")
        return errors
    for size in sorted(DEBT_SIZES):
        value = payload.get(size)
        if not isinstance(value, (int, float)) or isinstance(value, bool) or value <= 0:
            errors.append(f"{path}: '{size}' must be a positive int")
    return errors


def _extract_skill_stat_ids(requires: object) -> set[str]:
    """Recursively extracts '<kind>:<id>' strings from check/skill_gte/stat_gte
    conditions in a requires block (Step 21a real route rule)."""
    ids: set[str] = set()
    if requires is None:
        return ids
    if isinstance(requires, list):
        for entry in requires:
            ids.update(_extract_skill_stat_ids(entry))
        return ids
    if not isinstance(requires, dict):
        return ids
    for key, value in requires.items():
        if key in ("all", "any", "not"):
            ids.update(_extract_skill_stat_ids(value))
        elif key == "check" and isinstance(value, dict):
            if value.get("skill"):
                ids.add("skill:" + str(value["skill"]))
            if value.get("stat"):
                ids.add("stat:" + str(value["stat"]))
        elif key in ("skill_gte", "skill_lte") and isinstance(value, dict):
            if value.get("skill"):
                ids.add("skill:" + str(value["skill"]))
        elif key in ("stat_gte", "stat_lte") and isinstance(value, dict):
            if value.get("stat"):
                ids.add("stat:" + str(value["stat"]))
    return ids


def web_route_warnings(web: dict, nodes: list) -> list[str]:
    """Mirrors QuestLogic.web_route_warnings (scripts/quests/quest_logic.gd,
    Step 21a real route rule): ≥2 routes must use distinct skill/stat ids
    (from check/skill_gte/stat_gte in requires), plus ≥1 route with no
    skill/stat requirement. Returns warnings, not errors."""
    warnings: list[str] = []
    distinct_skill_stats: set[str] = set()
    has_no_skill_stat_requirement = False
    for node in nodes:
        requires = node.get("requires")
        ids = _extract_skill_stat_ids(requires)
        if not ids:
            has_no_skill_stat_requirement = True
        else:
            distinct_skill_stats.update(ids)
    web_id = web.get("id")
    goal = web.get("goal")
    if len(distinct_skill_stats) < 2:
        warnings.append(
            f"web '{web_id}': goal '{goal}' has only {len(distinct_skill_stats)} "
            f"distinct skill/stat route(s), need 2+"
        )
    if not has_no_skill_stat_requirement:
        warnings.append(f"web '{web_id}': goal '{goal}' has no route with no skill/stat requirement")
    return warnings


def validate_check_fail_forward(path: Path, field_prefix: str, cond: object) -> list[str]:
    """Recursively checks every `check` condition nested in cond (through
    all/any/not) for a `fail_forward` field (.claude/rules/data-json.md)."""
    errors: list[str] = []
    if cond is None:
        return errors
    if isinstance(cond, list):
        for entry in cond:
            errors.extend(validate_check_fail_forward(path, field_prefix, entry))
        return errors
    if not isinstance(cond, dict):
        return errors
    for key, value in cond.items():
        if key in ("all", "any", "not"):
            errors.extend(validate_check_fail_forward(path, field_prefix, value))
        elif key == "check" and isinstance(value, dict) and "fail_forward" not in value:
            errors.append(f"{path}: {field_prefix}.check missing required field 'fail_forward'")
    return errors


def validate_set_npc_state_payload(path: Path, field_prefix: str, payload: object, npc_ids: set[str]) -> list[str]:
    """Checks a `set_npc_state` effect payload (data_templates.md section 2):
    npc present in data/npcs, state one of NPC_STATES, until_flag (if present) a string."""
    errors: list[str] = []
    if not isinstance(payload, dict):
        errors.append(f"{path}: {field_prefix} must be an object")
        return errors
    npc = payload.get("npc")
    if not npc:
        errors.append(f"{path}: {field_prefix}.npc missing required field")
    elif npc_ids and npc not in npc_ids:
        errors.append(f"{path}: {field_prefix}.npc '{npc}' not found in npcs")
    state = payload.get("state")
    if state not in NPC_STATES:
        errors.append(f"{path}: {field_prefix}.state '{state}' is not one of {sorted(NPC_STATES)}")
    return errors


def validate_move_npc_home_payload(path: Path, field_prefix: str, payload: object, npc_ids: set[str], location_ids: set[str]) -> list[str]:
    """Checks a `move_npc_home` effect payload (data_templates.md section 2):
    npc present in data/npcs, location present in data/locations."""
    errors: list[str] = []
    if not isinstance(payload, dict):
        errors.append(f"{path}: {field_prefix} must be an object")
        return errors
    npc = payload.get("npc")
    if not npc:
        errors.append(f"{path}: {field_prefix}.npc missing required field")
    elif npc_ids and npc not in npc_ids:
        errors.append(f"{path}: {field_prefix}.npc '{npc}' not found in npcs")
    location = payload.get("location")
    if not location:
        errors.append(f"{path}: {field_prefix}.location missing required field")
    elif location_ids and location not in location_ids:
        errors.append(f"{path}: {field_prefix}.location '{location}' not found in locations")
    return errors


def validate_effects_array(
    path: Path,
    field_prefix: str,
    effects: object,
    text_keys: set[str],
    npc_ids: set[str],
    trait_ids: set[str],
    location_ids: set[str] | None = None,
) -> list[str]:
    """Checks an effects[] array (data_templates.md section 2): every key
    known/stubbed, with add_debt/trait_delta/set_npc_state/move_npc_home/
    spawn_npc payloads checked further."""
    location_ids = location_ids if location_ids is not None else set()
    errors: list[str] = []
    if not isinstance(effects, list):
        errors.append(f"{path}: {field_prefix} must be a list")
        return errors
    for effect in effects:
        if not isinstance(effect, dict) or not effect:
            continue
        key = next(iter(effect.keys()))
        if key not in KNOWN_EFFECT_KEYS and key not in STUBBED_EFFECT_KEYS:
            errors.append(f"{path}: {field_prefix} unknown effect key '{key}'")
        if key == "add_debt":
            errors.extend(validate_add_debt_payload(path, f"{field_prefix}.add_debt", effect["add_debt"], text_keys, npc_ids))
        if key == "trait_delta":
            errors.extend(validate_trait_delta_payload(path, f"{field_prefix}.trait_delta", effect["trait_delta"], npc_ids, trait_ids))
        if key == "set_npc_state":
            errors.extend(validate_set_npc_state_payload(path, f"{field_prefix}.set_npc_state", effect["set_npc_state"], npc_ids))
        if key == "move_npc_home":
            errors.extend(validate_move_npc_home_payload(path, f"{field_prefix}.move_npc_home", effect["move_npc_home"], npc_ids, location_ids))
        if key == "spawn_npc":
            spawn_target = effect["spawn_npc"]
            if npc_ids and spawn_target not in npc_ids:
                errors.append(f"{path}: {field_prefix}.spawn_npc '{spawn_target}' not found in npcs")
    return errors


def validate_objective(
    path: Path, obj: object, location_ids: set[str], npc_ids: set[str], text_keys: set[str], seen_ids: set[str]
) -> list[str]:
    """Checks one objectives[] entry (data_templates.md section 5): unique
    non-empty id, a schema-legal type (unsupported-but-legal types only warn),
    per-type required fields, and label_key (if present) resolves."""
    errors: list[str] = []
    if not isinstance(obj, dict):
        errors.append(f"{path}: objectives entry must be an object")
        return errors
    obj_id = obj.get("id")
    if not obj_id:
        errors.append(f"{path}: objectives missing required field 'id'")
        obj_id = ""
    elif obj_id in seen_ids:
        errors.append(f"{path}: objectives duplicate objective id '{obj_id}'")
    else:
        seen_ids.add(obj_id)
    obj_type = obj.get("type")
    if obj_type not in SCHEMA_OBJECTIVE_TYPES:
        errors.append(f"{path}: objectives.{obj_id} unknown objective type '{obj_type}'")
    elif obj_type not in SUPPORTED_OBJECTIVE_TYPES:
        print(f"WARNING: {path}: objectives.{obj_id} type '{obj_type}' is not yet supported by QuestRunner")
    if obj_type == "go_to":
        location = obj.get("location")
        if location and location_ids and location not in location_ids:
            errors.append(f"{path}: objectives.{obj_id}.location '{location}' not found in locations")
    elif obj_type == "talk_to":
        npc = obj.get("npc")
        if npc and npc_ids and npc not in npc_ids:
            errors.append(f"{path}: objectives.{obj_id}.npc '{npc}' not found in npcs")
    elif obj_type == "have_item":
        if not obj.get("item"):
            errors.append(f"{path}: objectives.{obj_id}.item missing required field")
    elif obj_type == "choice":
        options = obj.get("options")
        if not isinstance(options, list) or len(options) == 0:
            errors.append(f"{path}: objectives.{obj_id}.options missing or empty required field")
    elif obj_type == "wait_until":
        days = obj.get("days")
        if not isinstance(days, (int, float)) or isinstance(days, bool) or days <= 0:
            errors.append(f"{path}: objectives.{obj_id}.days must be a positive int")
    elif obj_type == "use_object":
        if not obj.get("object_id"):
            errors.append(f"{path}: objectives.{obj_id}.object_id missing required field")
    label_key = obj.get("label_key")
    if label_key and text_keys and label_key not in text_keys:
        errors.append(f"{path}: objectives.{obj_id}.label_key '{label_key}' not found in {TEXT_EN_PATH}")
    return errors


def validate_timer(
    path: Path, timer: object, text_keys: set[str], npc_ids: set[str], trait_ids: set[str]
) -> list[str]:
    """Checks one timers[] entry (data_templates.md section 5): required id,
    positive int days, and on_expire[] effects."""
    errors: list[str] = []
    if not isinstance(timer, dict):
        errors.append(f"{path}: timers entry must be an object")
        return errors
    timer_id = timer.get("id")
    if not timer_id:
        errors.append(f"{path}: timers missing required field 'id'")
        timer_id = ""
    days = timer.get("days")
    if not isinstance(days, (int, float)) or isinstance(days, bool) or days <= 0:
        errors.append(f"{path}: timers.{timer_id}.days must be a positive int")
    errors.extend(validate_effects_array(path, f"timers.{timer_id}.on_expire", timer.get("on_expire"), text_keys, npc_ids, trait_ids))
    return errors


def validate_quest_node(
    path: Path, payload: dict, text_keys: set[str], location_ids: set[str], npc_ids: set[str], trait_ids: set[str], quest_ids: set[str]
) -> list[str]:
    """Checks a quest_node entry (data_templates.md section 5): required
    route_type/district/title_key, non-empty objectives[], delivers.{clue,
    suspense,comedy}, on_complete[] effects, timers[], unlocks[] (unknown
    targets warn, Decision 4), and requires' `check`s all carry fail_forward."""
    errors: list[str] = []
    for field in ("route_type", "district", "title_key"):
        if not payload.get(field):
            errors.append(f"{path}: missing required field '{field}'")
    title_key = payload.get("title_key")
    if title_key and text_keys and title_key not in text_keys:
        errors.append(f"{path}: title_key '{title_key}' not found in {TEXT_EN_PATH}")
    objectives = payload.get("objectives")
    if not isinstance(objectives, list) or len(objectives) == 0:
        errors.append(f"{path}: missing or empty required field 'objectives'")
    else:
        seen_ids: set[str] = set()
        for obj in objectives:
            errors.extend(validate_objective(path, obj, location_ids, npc_ids, text_keys, seen_ids))
    delivers = payload.get("delivers")
    if not isinstance(delivers, dict):
        errors.append(f"{path}: missing required field 'delivers'")
    else:
        for key in ("clue", "suspense", "comedy"):
            if not delivers.get(key):
                errors.append(f"{path}: delivers.{key} missing required field")
    on_complete = payload.get("on_complete")
    if not isinstance(on_complete, list):
        errors.append(f"{path}: missing required field 'on_complete' (array)")
    else:
        errors.extend(validate_effects_array(path, "on_complete", on_complete, text_keys, npc_ids, trait_ids))
    for timer in payload.get("timers", []) or []:
        errors.extend(validate_timer(path, timer, text_keys, npc_ids, trait_ids))
    for target_id in payload.get("unlocks", []) or []:
        if quest_ids and target_id not in quest_ids:
            print(f"WARNING: {path}: unlocks '{target_id}' not found in quests")
    errors.extend(validate_check_fail_forward(path, "requires", payload.get("requires")))
    return errors


def validate_add_schedule_override_payload(path: Path, field_prefix: str, payload: object, npc_ids: set[str], npc_overrides: dict[str, set[str]]) -> list[str]:
    """Checks an `add_schedule_override` effect payload: npc present in
    data/npcs, override_id present in that NPC's own schedule_overrides ids."""
    errors: list[str] = []
    if not isinstance(payload, dict):
        errors.append(f"{path}: {field_prefix} must be an object")
        return errors
    npc = payload.get("npc")
    if not npc:
        errors.append(f"{path}: {field_prefix}.npc missing required field")
    elif npc_ids and npc not in npc_ids:
        errors.append(f"{path}: {field_prefix}.npc '{npc}' not found in npcs")
    override_id = payload.get("override_id")
    if npc in npc_overrides and override_id not in npc_overrides.get(npc, set()):
        errors.append(f"{path}: {field_prefix}.override_id '{override_id}' not found on npc '{npc}' schedule_overrides")
    return errors


def validate_side_quest_solution(
    path: Path,
    solution: object,
    text_keys: set[str],
    npc_ids: set[str],
    trait_ids: set[str],
    npc_overrides: dict[str, set[str]],
    seen_ids: set[str],
) -> list[str]:
    """Checks one solutions[] entry (data_templates.md section 6): unique
    non-empty id, label_key (resolving), effects[] (add_schedule_override
    payloads checked further), and requires' checks all carry fail_forward."""
    errors: list[str] = []
    if not isinstance(solution, dict):
        errors.append(f"{path}: solutions entry must be an object")
        return errors
    solution_id = solution.get("id")
    if not solution_id:
        errors.append(f"{path}: solutions missing required field 'id'")
        solution_id = ""
    elif solution_id in seen_ids:
        errors.append(f"{path}: solutions duplicate solution id '{solution_id}'")
    else:
        seen_ids.add(solution_id)
    label_key = solution.get("label_key")
    if not label_key:
        errors.append(f"{path}: solutions.{solution_id}.label_key missing required field")
    elif text_keys and label_key not in text_keys:
        errors.append(f"{path}: solutions.{solution_id}.label_key '{label_key}' not found in {TEXT_EN_PATH}")
    effects = solution.get("effects")
    if not isinstance(effects, list):
        errors.append(f"{path}: solutions.{solution_id}.effects missing required field (array)")
    else:
        errors.extend(validate_effects_array(path, f"solutions.{solution_id}.effects", effects, text_keys, npc_ids, trait_ids))
        for effect in effects:
            if isinstance(effect, dict) and effect and next(iter(effect.keys())) == "add_schedule_override":
                errors.extend(
                    validate_add_schedule_override_payload(
                        path, f"solutions.{solution_id}.effects.add_schedule_override", effect["add_schedule_override"], npc_ids, npc_overrides
                    )
                )
    errors.extend(validate_check_fail_forward(path, f"solutions.{solution_id}.requires", solution.get("requires")))
    return errors


def validate_side_quest(
    path: Path,
    payload: dict,
    text_keys: set[str],
    location_ids: set[str],
    npc_ids: set[str],
    trait_ids: set[str],
    quest_ids: set[str],
    npc_overrides: dict[str, set[str]],
) -> list[str]:
    """Checks a side_quest entry (data_templates.md section 6): required
    giver/title_key/setup_key/comedy_beat_key (resolving text keys),
    giver/actors/location present in npcs/locations, reveal.id +
    reveal.clue_text_key (resolving), a non-empty solutions[] with unique ids,
    fail_state.followup_quest (unknown target warns, same as a quest_node's
    unlocks), and available_when's checks all carry fail_forward."""
    errors: list[str] = []
    for field in ("giver", "title_key", "setup_key", "comedy_beat_key"):
        if not payload.get(field):
            errors.append(f"{path}: missing required field '{field}'")
    for key in ("title_key", "setup_key", "comedy_beat_key"):
        value = payload.get(key)
        if value and text_keys and value not in text_keys:
            errors.append(f"{path}: {key} '{value}' not found in {TEXT_EN_PATH}")
    giver = payload.get("giver")
    if giver and npc_ids and giver not in npc_ids:
        errors.append(f"{path}: giver '{giver}' not found in npcs")
    for actor in payload.get("actors", []) or []:
        if npc_ids and actor not in npc_ids:
            errors.append(f"{path}: actors '{actor}' not found in npcs")
    location = payload.get("location")
    if location and location_ids and location not in location_ids:
        errors.append(f"{path}: location '{location}' not found in locations")
    reveal = payload.get("reveal")
    if not isinstance(reveal, dict):
        errors.append(f"{path}: missing required field 'reveal'")
    else:
        if not reveal.get("id"):
            errors.append(f"{path}: reveal.id missing required field")
        clue_text_key = reveal.get("clue_text_key")
        if not clue_text_key:
            errors.append(f"{path}: reveal.clue_text_key missing required field")
        elif text_keys and clue_text_key not in text_keys:
            errors.append(f"{path}: reveal.clue_text_key '{clue_text_key}' not found in {TEXT_EN_PATH}")
    solutions = payload.get("solutions")
    if not isinstance(solutions, list) or len(solutions) == 0:
        errors.append(f"{path}: missing or empty required field 'solutions'")
    else:
        seen_ids: set[str] = set()
        for solution in solutions:
            errors.extend(validate_side_quest_solution(path, solution, text_keys, npc_ids, trait_ids, npc_overrides, seen_ids))
    fail_state = payload.get("fail_state")
    if isinstance(fail_state, dict) and "followup_quest" in fail_state:
        followup_id = fail_state["followup_quest"]
        if quest_ids and followup_id not in quest_ids:
            print(f"WARNING: {path}: fail_state.followup_quest '{followup_id}' not found in quests")
    errors.extend(validate_check_fail_forward(path, "available_when", payload.get("available_when")))
    return errors


def validate_world_rules(path: Path, payload: object, text_keys: set[str], npc_ids: set[str], trait_ids: set[str]) -> list[str]:
    """Checks data/rules/world_rules.json (data_templates.md section 13):
    rules[] unique non-empty ids, cooldown_days (if present) an int >= 0,
    once (if present) a bool, effects[] valid, and `when` conditions' `check`s
    carry fail_forward."""
    errors: list[str] = []
    if not isinstance(payload, dict):
        errors.append(f"{path}: root must be a JSON object")
        return errors
    rules = payload.get("rules")
    if not isinstance(rules, list) or len(rules) == 0:
        errors.append(f"{path}: missing or empty required field 'rules'")
        return errors
    seen_ids: set[str] = set()
    for rule in rules:
        if not isinstance(rule, dict):
            errors.append(f"{path}: rules entry must be an object")
            continue
        rule_id = rule.get("id")
        if not rule_id:
            errors.append(f"{path}: rules missing required field 'id'")
            rule_id = ""
        elif rule_id in seen_ids:
            errors.append(f"{path}: rules duplicate rule id '{rule_id}'")
        else:
            seen_ids.add(rule_id)
        if "cooldown_days" in rule:
            cooldown = rule.get("cooldown_days")
            if not isinstance(cooldown, (int, float)) or isinstance(cooldown, bool) or cooldown < 0:
                errors.append(f"{path}: rules.{rule_id}.cooldown_days must be an int >= 0")
        if "once" in rule and not isinstance(rule.get("once"), bool):
            errors.append(f"{path}: rules.{rule_id}.once must be a bool")
        effects = rule.get("effects")
        if not isinstance(effects, list):
            errors.append(f"{path}: rules.{rule_id}.effects missing required field (array)")
        else:
            errors.extend(validate_effects_array(path, f"rules.{rule_id}.effects", effects, text_keys, npc_ids, trait_ids))
        errors.extend(validate_check_fail_forward(path, f"rules.{rule_id}.when", rule.get("when")))
    return errors


def validate_vacancies(path: Path, payload: object, npc_ids: set[str]) -> list[str]:
    """Checks data/rules/vacancies.json (data_templates.md section 13):
    roles.<role>.when_vacant_for_days a positive int, fill_from a non-empty
    list present in data/npcs, and select_by's `check`s carry fail_forward."""
    errors: list[str] = []
    if not isinstance(payload, dict):
        errors.append(f"{path}: root must be a JSON object")
        return errors
    roles = payload.get("roles")
    if not isinstance(roles, dict) or len(roles) == 0:
        errors.append(f"{path}: missing or empty required field 'roles'")
        return errors
    for role_id, role in roles.items():
        if not isinstance(role, dict):
            errors.append(f"{path}: roles.{role_id} must be an object")
            continue
        days = role.get("when_vacant_for_days")
        if not isinstance(days, (int, float)) or isinstance(days, bool) or days <= 0:
            errors.append(f"{path}: roles.{role_id}.when_vacant_for_days must be a positive int")
        fill_from = role.get("fill_from")
        if not isinstance(fill_from, list) or len(fill_from) == 0:
            errors.append(f"{path}: roles.{role_id}.fill_from missing or empty required field")
        else:
            for npc_id in fill_from:
                if npc_ids and npc_id not in npc_ids:
                    errors.append(f"{path}: roles.{role_id}.fill_from '{npc_id}' not found in npcs")
        errors.extend(validate_check_fail_forward(path, f"roles.{role_id}.select_by", role.get("select_by")))
    return errors


def validate_tutorial(path: Path, payload: object, text_keys: set[str]) -> list[str]:
    """Checks data/tutorial/tutorial_steps.json (data_templates.md section 19):
    `steps` a non-empty list of unique snake_case `id`s, `text_key` present in
    data/text/en.json, `complete_on` exactly one of {"input": true}/{"event": name}."""
    errors: list[str] = []
    if not isinstance(payload, dict):
        errors.append(f"{path}: root must be a JSON object")
        return errors
    steps = payload.get("steps")
    if not isinstance(steps, list) or len(steps) == 0:
        errors.append(f"{path}: missing or empty required field 'steps'")
        return errors
    seen_ids: set[str] = set()
    for step in steps:
        if not isinstance(step, dict):
            errors.append(f"{path}: steps entry must be an object")
            continue
        step_id = step.get("id")
        if not step_id or not SNAKE_CASE_RE.match(step_id):
            errors.append(f"{path}: steps id '{step_id}' is missing or not snake_case")
            step_id = step_id or ""
        elif step_id in seen_ids:
            errors.append(f"{path}: steps duplicate step id '{step_id}'")
        else:
            seen_ids.add(step_id)
        text_key = step.get("text_key")
        if not text_key:
            errors.append(f"{path}: steps.{step_id}.text_key missing required field")
        elif text_keys and text_key not in text_keys:
            errors.append(f"{path}: steps.{step_id}.text_key '{text_key}' not found in {TEXT_EN_PATH}")
        complete_on = step.get("complete_on")
        if not isinstance(complete_on, dict) or len(complete_on) == 0:
            errors.append(f"{path}: steps.{step_id}.complete_on missing required field")
            continue
        has_input = "input" in complete_on
        has_event = "event" in complete_on
        if has_input == has_event:
            errors.append(f"{path}: steps.{step_id}.complete_on must have exactly one of input/event")
    return errors


def validate_city_state(path: Path, payload: object) -> list[str]:
    """Checks data/city_state/city_state.json (data_templates.md section 12,
    systems/city-state.md): `vars` has exactly the six known city variable
    ids, each a number in 0-100; each `visual_thresholds[]` entry's `var` is
    a known city variable, has exactly one of gte/lte (a number in 0-100),
    and a snake_case `world_state`."""
    errors: list[str] = []
    if not isinstance(payload, dict):
        errors.append(f"{path}: root must be a JSON object")
        return errors
    city_vars = payload.get("vars")
    if not isinstance(city_vars, dict):
        errors.append(f"{path}: missing or invalid required field 'vars'")
    else:
        if set(city_vars.keys()) != CITY_VAR_IDS:
            errors.append(f"{path}: vars must have exactly the ids {sorted(CITY_VAR_IDS)}")
        for var_id, value in city_vars.items():
            if not isinstance(value, (int, float)) or isinstance(value, bool) or not (0 <= value <= 100):
                errors.append(f"{path}: vars.{var_id} must be a number in 0..100")
    thresholds = payload.get("visual_thresholds")
    if not isinstance(thresholds, list):
        errors.append(f"{path}: missing or invalid required field 'visual_thresholds'")
        return errors
    for i, threshold in enumerate(thresholds):
        if not isinstance(threshold, dict):
            errors.append(f"{path}: visual_thresholds[{i}] must be an object")
            continue
        var_id = threshold.get("var")
        if not var_id or var_id not in CITY_VAR_IDS:
            errors.append(f"{path}: visual_thresholds[{i}].var '{var_id}' is not a known city variable")
        has_gte = "gte" in threshold
        has_lte = "lte" in threshold
        if has_gte == has_lte:
            errors.append(f"{path}: visual_thresholds[{i}] must have exactly one of gte/lte")
        else:
            bound = threshold.get("gte") if has_gte else threshold.get("lte")
            if not isinstance(bound, (int, float)) or isinstance(bound, bool) or not (0 <= bound <= 100):
                errors.append(f"{path}: visual_thresholds[{i}] gte/lte must be a number in 0..100")
        world_state = threshold.get("world_state")
        if not world_state or not SNAKE_CASE_RE.match(str(world_state)):
            errors.append(f"{path}: visual_thresholds[{i}].world_state '{world_state}' is not a snake_case string")
    return errors


def validate_city_demos(path: Path, payload: object, text_keys: set[str]) -> list[str]:
    """Checks data/debug/city_demos.json (step16-plan.md): `demos` is a
    non-empty Array of {id, text_key, var, value} entries (unique ids);
    `var`/`value` are optional (the `city_reset` entry has neither), but when
    present `var` is a known city variable and `value` is a number in 0-100;
    `text_key` is required and must resolve in data/text/en.json."""
    errors: list[str] = []
    if not isinstance(payload, dict):
        errors.append(f"{path}: root must be a JSON object")
        return errors
    demos = payload.get("demos")
    if not isinstance(demos, list) or len(demos) == 0:
        errors.append(f"{path}: missing or empty required field 'demos'")
        return errors
    seen_ids: set[str] = set()
    for i, entry in enumerate(demos):
        if not isinstance(entry, dict):
            errors.append(f"{path}: demos[{i}] must be an object")
            continue
        entry_id = entry.get("id")
        if not entry_id:
            errors.append(f"{path}: demos[{i}] missing required field 'id'")
        elif entry_id in seen_ids:
            errors.append(f"{path}: duplicate demos id '{entry_id}'")
        else:
            seen_ids.add(entry_id)
        var_id = entry.get("var")
        if var_id is not None and var_id not in CITY_VAR_IDS:
            errors.append(f"{path}: demos[{i}].var '{var_id}' is not a known city variable")
        entry_value = entry.get("value")
        if entry_value is not None and (
            not isinstance(entry_value, (int, float)) or isinstance(entry_value, bool) or not (0 <= entry_value <= 100)
        ):
            errors.append(f"{path}: demos[{i}].value must be a number in 0..100")
        text_key = entry.get("text_key")
        if not text_key:
            errors.append(f"{path}: demos[{i}] missing required field 'text_key'")
        elif text_keys and text_key not in text_keys:
            errors.append(f"{path}: demos[{i}].text_key '{text_key}' not found in {TEXT_EN_PATH}")
    return errors


def load_npc_schedule_override_ids() -> dict[str, set[str]]:
    """Maps every NPC id to the set of its own `schedule_overrides[].id`s
    (data_templates.md section 3), for checking `add_schedule_override` targets."""
    overrides_by_npc: dict[str, set[str]] = {}
    if not NPCS_DIR.exists():
        return overrides_by_npc
    for path in NPCS_DIR.glob("*.json"):
        try:
            payload = json.loads(path.read_text(encoding="utf-8"))
        except json.JSONDecodeError:
            continue
        if isinstance(payload, dict):
            npc_id = payload.get("id") or path.stem
            ids: set[str] = set()
            for override in payload.get("schedule_overrides", []) or []:
                if isinstance(override, dict) and override.get("id"):
                    ids.add(override["id"])
            overrides_by_npc[npc_id] = ids
    return overrides_by_npc


LAB_SETUP_VERBS = {"set_need", "load_fixture", "set_skill_level", "invoke_set_skill_level", "add_skill_xp", "add_perk", "set_stat", "run_check"}
LAB_ACTION_VERBS = {"jump_hours", "migrate"}
LAB_ASSERT_VERBS = {"need_lte", "need_gte", "save_field_exists", "save_field_eq", "skill_level_gte", "has_perk", "check_logged"}
LAB_KNOWN_SYSTEMS = {"needs", "economy", "jobs", "relationships", "build_mode", "activities", "save", "skills"}


def validate_lab_scenarios(path: Path, payload: object, text_keys: set[str]) -> list[str]:
    """Checks data/debug/lab_scenarios.json (data_templates.md section 24):
    `scenarios` is a list of objects with id, name_key, requires_system,
    setup[], actions[] and asserts[]; all verbs must be known."""
    errors: list[str] = []
    if not isinstance(payload, dict):
        errors.append(f"{path}: root must be a JSON object")
        return errors
    scenarios = payload.get("scenarios")
    if not isinstance(scenarios, list):
        errors.append(f"{path}: missing or non-array 'scenarios'")
        return errors
    seen_ids: set[str] = set()
    for i, entry in enumerate(scenarios):
        if not isinstance(entry, dict):
            errors.append(f"{path}: scenarios[{i}] must be an object")
            continue
        entry_id = entry.get("id")
        if not entry_id:
            errors.append(f"{path}: scenarios[{i}] missing 'id'")
        elif entry_id in seen_ids:
            errors.append(f"{path}: duplicate scenario id '{entry_id}'")
        else:
            seen_ids.add(str(entry_id))
        name_key = entry.get("name_key")
        if not name_key:
            errors.append(f"{path}: scenarios[{i}] missing 'name_key'")
        elif text_keys and name_key not in text_keys:
            errors.append(f"{path}: scenarios[{i}].name_key '{name_key}' not in en.json")
        req = entry.get("requires_system")
        if req is not None and req not in LAB_KNOWN_SYSTEMS:
            errors.append(f"{path}: scenarios[{i}].requires_system '{req}' is not a known system")
        for j, step in enumerate(entry.get("setup", []) or []):
            if not isinstance(step, dict) or not any(k in LAB_SETUP_VERBS for k in step):
                errors.append(f"{path}: scenarios[{i}].setup[{j}] uses unknown verb: {list(step.keys()) if isinstance(step, dict) else step}")
        for j, action in enumerate(entry.get("actions", []) or []):
            if not isinstance(action, dict) or not any(k in LAB_ACTION_VERBS for k in action):
                errors.append(f"{path}: scenarios[{i}].actions[{j}] uses unknown verb: {list(action.keys()) if isinstance(action, dict) else action}")
        for j, assertion in enumerate(entry.get("asserts", []) or []):
            if not isinstance(assertion, dict) or not any(k in LAB_ASSERT_VERBS for k in assertion):
                errors.append(f"{path}: scenarios[{i}].asserts[{j}] uses unknown verb: {list(assertion.keys()) if isinstance(assertion, dict) else assertion}")
    return errors


def validate_web(path: Path, payload: dict, quests_by_id: dict) -> list[str]:
    """Checks a web entry (data_templates.md section 5): required title_key/
    goal, nodes[] each resolve to a known quest_node, min_nodes_to_clear a
    positive int, and prints (non-blocking) any web_route_warnings."""
    errors: list[str] = []
    for field in ("title_key", "goal"):
        if not payload.get(field):
            errors.append(f"{path}: missing required field '{field}'")
    nodes = payload.get("nodes")
    if not isinstance(nodes, list) or len(nodes) == 0:
        errors.append(f"{path}: missing or empty required field 'nodes'")
        return errors
    node_payloads: list[dict] = []
    for node_id in nodes:
        node = quests_by_id.get(node_id)
        if not isinstance(node, dict) or node.get("type") != "quest_node":
            errors.append(f"{path}: nodes '{node_id}' not found as a quest_node")
        else:
            node_payloads.append(node)
    min_nodes = payload.get("min_nodes_to_clear")
    if not isinstance(min_nodes, (int, float)) or isinstance(min_nodes, bool) or min_nodes < 1:
        errors.append(f"{path}: min_nodes_to_clear must be a positive int")
    for warning in web_route_warnings(payload, node_payloads):
        print(f"WARNING: {path}: {warning}")
    return errors


def load_quests_by_id() -> dict[str, dict]:
    """Maps every data/quests/*.json id to its parsed payload (falls back to filename stem)."""
    quests: dict[str, dict] = {}
    if not QUESTS_DIR.exists():
        return quests
    for path in QUESTS_DIR.glob("*.json"):
        try:
            payload = json.loads(path.read_text(encoding="utf-8"))
        except json.JSONDecodeError:
            continue
        if isinstance(payload, dict):
            quests[payload.get("id") or path.stem] = payload
    return quests


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--file", help="validate a single file instead of all of data/")
    args = parser.parse_args()

    files = collect_files(args.file)
    errors: list[str] = []
    ids_by_folder: dict[Path, dict[str, Path]] = defaultdict(dict)
    text_keys = load_text_keys()
    need_ids = load_need_ids()
    location_ids = load_location_ids()
    npc_ids = load_npc_ids()
    trait_ids = load_trait_ids()
    npc_memory_tags = load_npc_memory_tags()
    quests_by_id = load_quests_by_id()
    quest_ids = set(quests_by_id.keys())
    npc_overrides = load_npc_schedule_override_ids()

    for path in files:
        if not path.exists():
            errors.append(f"{path}: file not found")
            continue
        try:
            payload = json.loads(path.read_text(encoding="utf-8"))
        except json.JSONDecodeError as exc:
            errors.append(f"{path}: parse error: {exc}")
            continue

        item_id = payload.get("id") if isinstance(payload, dict) else None
        if item_id is not None:
            folder = path.parent
            seen = ids_by_folder[folder]
            if item_id in seen:
                errors.append(f"{path}: duplicate id '{item_id}' (also in {seen[item_id]})")
            else:
                seen[item_id] = path

        if path.parent == OBJECTS_DIR:
            errors.extend(validate_object(path, payload, text_keys))
        if path.parent == RULES_DIR and path.name == "needs.json":
            errors.extend(validate_needs(path, payload))
        if path.parent == RULES_DIR and path.name == "debt_sizes.json":
            errors.extend(validate_debt_sizes(path, payload))
        if path.parent == RULES_DIR and path.name == "traits.json":
            errors.extend(validate_traits_rules(path, payload, trait_ids))
        if path.parent == RULES_DIR and path.name == "world_rules.json":
            errors.extend(validate_world_rules(path, payload, text_keys, npc_ids, trait_ids))
        if path.parent == RULES_DIR and path.name == "vacancies.json":
            errors.extend(validate_vacancies(path, payload, npc_ids))
        if path.parent == CITY_STATE_DIR and path.name == "city_state.json":
            errors.extend(validate_city_state(path, payload))
        if path.parent == DEBUG_DIR and path.name == "city_demos.json":
            errors.extend(validate_city_demos(path, payload, text_keys))
        if path.parent == DEBUG_DIR and path.name == "lab_scenarios.json":
            errors.extend(validate_lab_scenarios(path, payload, text_keys))
        if path.parent == TUTORIAL_DIR and path.name == "tutorial_steps.json":
            errors.extend(validate_tutorial(path, payload, text_keys))
        if path.parent == ITEMS_DIR:
            errors.extend(validate_item(path, payload, text_keys, need_ids))
        if path.parent == LOCATIONS_DIR:
            errors.extend(validate_locations(path, payload, text_keys))
        if path.parent == NPCS_DIR:
            errors.extend(validate_npc(path, payload, text_keys, location_ids, trait_ids, npc_ids, quest_ids))
        if path.parent == RUMORS_DIR:
            errors.extend(validate_rumor(path, payload, text_keys, npc_ids, trait_ids))
        if path.parent == EVENTS_DIR:
            errors.extend(validate_event(path, payload, text_keys, npc_ids, location_ids, trait_ids))
        if path.parent == BARKS_DIR:
            errors.extend(validate_barks(path, payload, text_keys, npc_ids))
        elif path.parent == DIALOGUE_DIR:
            errors.extend(validate_dialogue(path, payload, text_keys, npc_ids, trait_ids, npc_memory_tags))
        if path.parent == QUESTS_DIR and isinstance(payload, dict):
            quest_type = payload.get("type")
            if quest_type == "web":
                errors.extend(validate_web(path, payload, quests_by_id))
            elif quest_type == "quest_node":
                errors.extend(validate_quest_node(path, payload, text_keys, location_ids, npc_ids, trait_ids, quest_ids))
            elif quest_type == "side_quest":
                errors.extend(
                    validate_side_quest(path, payload, text_keys, location_ids, npc_ids, trait_ids, quest_ids, npc_overrides)
                )
            else:
                errors.append(f"{path}: type '{quest_type}' is not 'web', 'quest_node' or 'side_quest'")

    for error in errors:
        print(error)

    if errors:
        print(f"VALIDATE_DATA: FAIL ({len(errors)} error(s))")
        return 1

    print(f"VALIDATE_DATA: PASS ({len(files)} file(s) checked)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
