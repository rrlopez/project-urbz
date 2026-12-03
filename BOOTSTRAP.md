# BOOTSTRAP.md: AI-First Project Setup for UGNAYAN (Claude Code, Pro plan friendly)

> **For the human:** put this file in the project root next to a `docs/design/` folder containing the five design files, then follow Section 1. **For Claude Code:** when told to run a phase, read **only that phase** and the "Ground rules" below, do exactly what it says, keep chat output short, and stop at the end of the phase.

---

## Ground rules for this bootstrap (Claude: obey)

1. **Verify formats before writing config.** Claude Code's file formats change. Before creating `.claude/` files, fetch these official pages and extract only the frontmatter fields, file locations and hook JSON shape you need: `https://code.claude.com/docs/en/sub-agents.md`, `https://code.claude.com/docs/en/skills.md`, `https://code.claude.com/docs/en/hooks-guide.md`, `https://code.claude.com/docs/en/features-overview.md`. If the templates below differ from the docs, **follow the docs** and record the difference in `docs/wiki/decisions/ADR-0007-claude-config-format.md`.
2. **Never guess commands.** Run `godot --version` (or `godot4 --version`) and `godot --help` to confirm CLI flags before writing them anywhere. Record only verified commands in `docs/reference/commands.md`.
3. **Do not invent design content.** Everything about the game comes from `docs/design/*.md`. If something is missing, write it to `docs/wiki/open-questions.md`.
4. **Keep files short.** Always-loaded files (CLAUDE.md, index, status) must stay tiny. Agent and skill descriptions must be one or two lines.
5. **Be concise in chat:** list created files at the end in one compact block. No long explanations.
6. Commit at the end of each phase: `git add -A && git commit -m "bootstrap phase N"`.

---

## 1. Human steps (do once, about 10 minutes)

1. Install **Godot 4.x** (standard, not .NET), **Git**, **Python 3**, and **Claude Code** (sign in with your Pro account; do **not** set an `ANTHROPIC_API_KEY` environment variable, or Claude Code will bill API usage instead of your subscription).
2. Create the project folder and copy in the design files:

```bash
mkdir ugnayan && cd ugnayan
git init
mkdir -p docs/design
# copy these five files into docs/design/:
#   UGNAYAN_design_brief.md  UGNAYAN_data_templates.md  UGNAYAN_world_layout.md
#   UGNAYAN_prompt_sequence.md  UGNAYAN_art_bible_for_google_flow.md
# and copy this BOOTSTRAP.md into the project root
```

3. Start Claude Code on **Sonnet** (cheapest model that is good at this kind of work) and run the phases one at a time. **Run `/clear` between phases.**

```bash
claude --model sonnet
```

Then paste, one at a time:

```
Read BOOTSTRAP.md and execute Phase 1 only.
```
```
Read BOOTSTRAP.md and execute Phase 2 only.
```
```
Read BOOTSTRAP.md and execute Phase 3 only.
```

After Phase 3, delete `BOOTSTRAP.md` (or move it to `docs/wiki/`) and use the daily loop in Section 6.

---

## Phase 1: Scaffold, memory, agents, skills, hooks (no Godot yet)

### 1.1 Create this folder tree

```
CLAUDE.md
ASSETS.md
CHANGELOG.md
.gitignore
.claude/
  settings.json
  rules/        (gdscript.md, data-json.md, narrative-writing.md)
  agents/       (architect, implementer, data-author, reviewer, researcher, lore-keeper)
  skills/       (start-step, finish-step, verify-api, build-spec-card, add-npc, add-quest,
                 add-skill-job, add-cultural-ref, log-asset, bug-triage)
docs/
  design/       (already present: source of truth)
  wiki/
    index.md  status.md  workflow.md  open-questions.md  glossary.md
    decisions/  (ADR-0001 ... ADR-0007)
    systems/    (spec cards, built in Phase 3)
    plans/      (step plans, created by the architect)
  reference/
    commands.md  godot-api-notes.md
data/           (README.md only for now)
tools/
  check_all.sh  check_gd.sh  validate_data.py
  hooks/post_edit_check.py
tests/          (README.md only for now)
```

### 1.2 `CLAUDE.md` (project root; exact content, keep under 60 lines)

````markdown
# UGNAYAN: Project Memory

2.5D story-driven city life sim in Godot 4 (GDScript). Fictional Philippine city Santa Luningning. Original IP only.

## Source of truth (priority order)
1. docs/design/*.md (approved design; edits need the user's OK)
2. docs/wiki/decisions/ (ADRs) and docs/wiki/systems/ (spec cards distilled from the design)
3. Existing code and data
If something is not specified, DO NOT invent it. Add a question to docs/wiki/open-questions.md and ask.

## Navigation (read only what you need)
@docs/wiki/index.md
@docs/wiki/status.md
Use spec cards (docs/wiki/systems/<system>.md) first. Open full design docs only when a card is missing: grep, then read only the relevant section.

## Hard rules
- No hallucinated APIs. Godot/GDScript/addon calls must be verified (skill: verify-api). Verified facts live in docs/reference/.
- Nothing is "done" until `bash tools/check_all.sh` passes. Report the summary line, not full logs.
- Content (NPCs, quests, dialogue, items, schedules, jobs, skills, culture refs) lives in /data JSON following docs/design/UGNAYAN_data_templates.md. Never hardcode it.
- Controls: direct movement, keyboard (WASD/arrows) or controller. Use InputMap action names only. Every menu is focus-navigable.
- Original IP only. No names, art, UI, music or sounds from existing games. Fictional people and brands only.
- Log every external or AI-generated asset in ASSETS.md (skill: log-asset).
- One step at a time. No unrelated refactors. No features outside the current step.
- Be concise: no recaps, no restating the task.

## Workflow
/start-step N, then plan (architect), approve, implement (implementer), review (reviewer), then /finish-step N. Details: docs/wiki/workflow.md
Verified commands: docs/reference/commands.md
````

### 1.3 `.claude/settings.json`

Create this (adjust only if the verified docs require a different shape):

````json
{
  "permissions": {
    "allow": [
      "Bash(git status)",
      "Bash(git diff:*)",
      "Bash(git log:*)",
      "Bash(git add:*)",
      "Bash(git commit:*)",
      "Bash(ls:*)",
      "Bash(grep:*)",
      "Bash(python3 tools/*)",
      "Bash(bash tools/*)",
      "Bash(godot:*)",
      "Bash(godot4:*)"
    ],
    "ask": [
      "Edit(docs/design/**)",
      "Write(docs/design/**)"
    ],
    "deny": [
      "Bash(rm -rf:*)",
      "Bash(git push --force:*)",
      "Bash(git reset --hard:*)"
    ]
  },
  "hooks": {
    "PostToolUse": [
      {
        "matcher": "Write|Edit",
        "hooks": [
          { "type": "command", "command": "python3 tools/hooks/post_edit_check.py" }
        ]
      }
    ]
  }
}
````

**Why hooks:** hooks run outside the model, so checks cost no tokens unless they fail. Failures are sent back to Claude via stderr with exit code 2 (confirm this behavior in the hooks guide).

### 1.4 `.claude/rules/` (short, three files)

**`gdscript.md`**
````markdown
# GDScript rules
- Typed GDScript everywhere (typed vars, params, returns). snake_case files and functions, PascalCase classes.
- One responsibility per script. Systems are autoloads or nodes communicating through EventBus signals, not direct references.
- Content comes from the DataRegistry (JSON), never hardcoded.
- Player is CharacterBody3D moved directly; the navmesh is for NPCs.
- Use InputMap action names only. No raw key codes.
- Every new public function gets a one-line comment. Add or update a test when behavior changes.
- Verify any Godot API you are not certain of (skill: verify-api).
````

**`data-json.md`**
````markdown
# Data JSON rules
- Follow docs/design/UGNAYAN_data_templates.md exactly. IDs are snake_case, unique, never reused.
- Reference other content by ID only. Player-facing text uses localization keys in data/text/en.json.
- Use the shared condition and effect language (templates sections 1, 2, 18.4).
- Run `python3 tools/validate_data.py` after every data change.
- Quest webs: every goal needs 2+ routes using different skills or stats, plus one route with no requirement. Every check has fail_forward.
````

**`narrative-writing.md`**
````markdown
# Narrative and humor rules
- Tone: warm, quick-witted, humane. Humor targets power and situations, never poor people or regions.
- Show consequences, do not lecture. Hard moral choices, no obvious "right" answer.
- Filipino references work twice: readable by anyone, richer for Filipino players (design brief section 10A).
- Names, brands, politicians: fictional only. Invented text on signs.
- Equal-weight rule: each route delivers one clue, one suspense beat, one laugh.
- Flag anything that could read as a stereotype in docs/wiki/open-questions.md for human review.
````

### 1.5 `.claude/agents/` (subagents; keep descriptions to one line)

**`architect.md`**
````markdown
---
name: architect
description: Plans an implementation step before coding. Use for any step touching more than 3 files or adding a system.
tools: Read, Grep, Glob, Write
model: opus
---
You write implementation plans only. You never edit code or design docs.
1. Read the step from docs/design/UGNAYAN_prompt_sequence.md and the needed spec cards in docs/wiki/systems/. If a card is missing, say so and stop.
2. Write docs/wiki/plans/step-N.md (max 60 lines): goal; files to create or change; data files and schema sections used; signals and autoloads; ordered tasks (each small and testable); tests to add; Godot APIs that need verification; risks and open questions.
3. Do not invent requirements. Unknowns go under "Open questions".
4. Reply with a 10-line summary and the plan path.
````

**`implementer.md`**
````markdown
---
name: implementer
description: Implements an approved plan exactly, in small verified increments. Use after a plan is approved.
tools: Read, Grep, Glob, Write, Edit, Bash
model: sonnet
---
You implement the plan at the path you are given. Nothing more.
- Work task by task. After each task run `bash tools/check_all.sh`.
- Verify any uncertain Godot API with the verify-api skill before using it.
- Content goes in /data JSON. Follow .claude/rules/.
- If the plan is wrong or incomplete, stop and report; do not improvise features.
- If a check fails twice for the same reason, stop and report the exact error.
- Reply with: files changed, check result line, anything not done.
````

**`data-author.md`**
````markdown
---
name: data-author
description: Creates or edits game content JSON (NPCs, quests, dialogue, items, jobs, skills, culture refs) from the data templates.
tools: Read, Grep, Glob, Write, Edit, Bash
model: sonnet
---
You write content data only, never game code.
- Read the matching spec card and the schema section in docs/design/UGNAYAN_data_templates.md.
- Follow .claude/rules/data-json.md and narrative-writing.md. Keep names consistent with docs/wiki/glossary.md.
- Run `python3 tools/validate_data.py` and fix all errors.
- Reply with files created and validator result.
````

**`reviewer.md`**
````markdown
---
name: reviewer
description: Reviews a finished step against its plan, the spec cards and the rules. Read-only. Use before /finish-step.
tools: Read, Grep, Glob, Bash
model: sonnet
---
You review; you do not edit.
1. Read the plan (docs/wiki/plans/step-N.md), the diff (`git diff`), and the relevant spec cards.
2. Run `bash tools/check_all.sh`.
3. Check: plan fully done and nothing extra; no hardcoded content; no invented APIs (spot-check against docs/reference/godot-api-notes.md); controls rules; asset logging; tests added.
4. Reply: PASS or FAIL, then a list of findings (file:line, problem, fix). Max 20 lines.
````

**`researcher.md`**
````markdown
---
name: researcher
description: Looks up and verifies Godot or addon API facts from official docs, then records them. Use when an API is uncertain.
tools: Read, Grep, Glob, WebFetch, WebSearch, Write, Edit
model: haiku
---
Verify, do not guess.
- Use the installed Godot version (from docs/reference/commands.md) and official docs (docs.godotengine.org) or the addon's own repo.
- Append each verified fact to docs/reference/godot-api-notes.md as: class/method, signature, one-line behavior, source URL, Godot version, date.
- If you cannot verify, say "UNVERIFIED" and suggest a small test script to confirm.
- Reply with at most 5 lines.
````

**`lore-keeper.md`**
````markdown
---
name: lore-keeper
description: Checks new names, facts, jokes and cultural references against the story bible and glossary for consistency and sensitivity.
tools: Read, Grep, Glob, Edit, Write
model: sonnet
---
You protect story consistency.
- Compare new content to docs/design (story, NPC roster, districts, tone) and docs/wiki/glossary.md.
- Flag contradictions, real names or brands, stereotypes, and jokes that punch down. Never silently rewrite; list issues with file and line.
- Add new canonical names or terms to docs/wiki/glossary.md.
- Reply with at most 15 lines.
````

### 1.6 `.claude/skills/` (each is `<name>/SKILL.md`)

**`start-step/SKILL.md`**
````markdown
---
name: start-step
description: Begin build step N from the prompt sequence. Invoke as /start-step N.
---
Step: $ARGUMENTS
1. Read docs/wiki/status.md. Find the step in docs/design/UGNAYAN_prompt_sequence.md (grep "Prompt N") and read only that step.
2. List the spec cards it needs (docs/wiki/systems/). If one is missing, run the build-spec-card skill first.
3. If the step touches more than 3 files or adds a system: delegate to the `architect` subagent and show the user a 10-line summary, then WAIT for approval. Otherwise write a 5-line inline plan and ask for approval.
4. After approval: delegate to `implementer` with the plan path, then to `reviewer`.
5. Tell the user to run /finish-step N. Keep all output short.
````

**`finish-step/SKILL.md`**
````markdown
---
name: finish-step
description: Close a build step: run checks, update wiki, changelog and status, commit. Invoke as /finish-step N.
---
Step: $ARGUMENTS
1. Run `bash tools/check_all.sh`. If it fails, fix (max 2 attempts) or report the exact error.
2. Update docs/wiki/status.md (keep under 40 lines), add one line to CHANGELOG.md, update affected spec cards (Interfaces section) and docs/wiki/open-questions.md.
3. `git add -A` and commit with message "step N: <summary>".
4. Tell the user: run /clear before the next step.
````

**`verify-api/SKILL.md`**
````markdown
---
name: verify-api
description: Verify a Godot, GDScript or addon API before using it. Use whenever unsure about a class, method, signal or CLI flag.
---
1. `grep` docs/reference/godot-api-notes.md for the symbol. If found and the Godot version matches, use it.
2. If absent, delegate to the `researcher` subagent with the exact question. Wait for its verified note.
3. After writing code, run the syntax check (tools/check_gd.sh). Trust the engine error over memory.
4. Never claim an API exists without a note or a passing check.
````

**`build-spec-card/SKILL.md`**
````markdown
---
name: build-spec-card
description: Distill a system from the design docs into a short spec card in docs/wiki/systems/. Invoke as /build-spec-card <system>.
---
System: $ARGUMENTS (examples: input-controls, needs, clock-calendar, reputation, kuwaderno, npc-schedules, npc-traits-memory, dialogue, quests-webs, stats-skills, jobs, culture-refs, world-streaming, interiors, collectibles, save-load, city-state)
1. Grep docs/design for the relevant sections and read only those.
2. Write docs/wiki/systems/<system>.md, max 60 lines, with: Purpose; Data files and schema sections; Rules and numbers copied exactly; Interfaces (signals, autoloads, functions: "TBD" until implemented); Required tests; Source refs (file and section).
3. Facts only. Unknowns are marked OPEN and added to docs/wiki/open-questions.md. Never invent numbers.
4. Add a one-line entry to docs/wiki/index.md.
````

**`add-npc/SKILL.md`**
````markdown
---
name: add-npc
description: Add or edit an NPC (data, schedules, dialogue stub, barks). Invoke as /add-npc <id>.
---
NPC: $ARGUMENTS
1. Read docs/wiki/systems/npc-schedules.md, npc-traits-memory.md, and the NPC entry in docs/design/UGNAYAN_design_brief.md section 9 (grep the name).
2. Delegate to `data-author`: create data/npcs/<id>.json, schedules, dialogue and barks stubs, and text keys, from the templates.
3. Delegate to `lore-keeper` for consistency. Run `python3 tools/validate_data.py`.
4. Report in under 8 lines.
````

**`add-quest/SKILL.md`**
````markdown
---
name: add-quest
description: Add a quest node, web or side quest with the equal-weight rule. Invoke as /add-quest <id>.
---
Quest: $ARGUMENTS
1. Read docs/wiki/systems/quests-webs.md and design brief section 7 (grep).
2. Delegate to `data-author`. Required: 2+ routes using different skills or stats plus one no-requirement route; each route has one clue, one suspense beat and one comedy beat; every check has fail_forward.
3. Delegate to `lore-keeper`, then run the validator. Report in under 8 lines.
````

**`add-skill-job/SKILL.md`**
````markdown
---
name: add-skill-job
description: Add or edit a stat, skill, perk, title, job track or gig. Invoke as /add-skill-job <id>.
---
Target: $ARGUMENTS
1. Read docs/wiki/systems/stats-skills.md and jobs.md (and design brief section 6A if a card is missing).
2. Delegate to `data-author` using data templates section 18. Check linked_stat exists, boss NPC and location exist, promotion rules use the vacancy system.
3. Run the validator. Report in under 8 lines.
````

**`add-cultural-ref/SKILL.md`**
````markdown
---
name: add-cultural-ref
description: Add a Filipino cultural reference with its Pinoy Note. Invoke as /add-cultural-ref <id>.
---
Reference: $ARGUMENTS
1. Read docs/wiki/systems/culture-refs.md and design brief section 10A.
2. Delegate to `data-author` (data templates section 17): reference, note (1-2 funny sentences), set. It must work for a foreign player without explanation (layer one) and have a layer-two note.
3. Delegate to `lore-keeper` for sensitivity review. Run the validator. Report in under 8 lines.
````

**`log-asset/SKILL.md`**
````markdown
---
name: log-asset
description: Log an external or AI-generated asset in ASSETS.md. Use whenever an asset is added.
---
Append one row to ASSETS.md: file path, type, source (URL or tool), license, AI-generated (yes/no and which tool), prompt (if AI), date, where used.
If license or source is unknown, mark "UNKNOWN: do not ship" and add an item to docs/wiki/open-questions.md.
````

**`bug-triage/SKILL.md`**
````markdown
---
name: bug-triage
description: Structured debugging for a failing check, crash or wrong behavior. Invoke as /bug-triage <symptom>.
---
Symptom: $ARGUMENTS
1. Reproduce and capture the exact error or output (short). If it cannot be reproduced, say so.
2. List at most 3 hypotheses, ranked. Test the top one with the smallest experiment (print, test, or script).
3. Verify any suspect API with verify-api.
4. Fix the root cause only. Add a regression test. Run `bash tools/check_all.sh`.
5. Report: cause, fix, test added, in under 8 lines.
````

### 1.7 Wiki skeleton

- **`docs/wiki/index.md`**: a bullet list, one line per page (initially: workflow, status, open-questions, glossary, decisions, reference notes, systems cards as they are added). Max 40 lines.
- **`docs/wiki/status.md`**: sections Current step, Last completed, Next, Known issues, Blocked. Max 40 lines. Initial: "Current step: bootstrap".
- **`docs/wiki/open-questions.md`**: empty list with the format `- [ ] (date) question (source)`.
- **`docs/wiki/glossary.md`**: seed with project terms from the design docs: Kuwaderno, Trust, Influence, utang na loob, barangay, sari-sari, poso, Pinoy Note, Growth Points, Samahang Ilog, Ang Pamilya, Bagong Look, Santa Luningning, and all stat and skill names. One line each.
- **`docs/wiki/workflow.md`** (exact content):

````markdown
# Workflow (AI-first, Pro-plan friendly)

## Daily loop
1. `claude --model sonnet` (or `/model sonnet`). New session per step; `/clear` between steps.
2. `/start-step N`: plan, approve, implement, review.
3. `/finish-step N`: checks, wiki, changelog, commit.

## Rules of thumb
- Plan with Opus only when a step is complex (the architect subagent uses it). Everything else uses Sonnet; research uses Haiku.
- Spec cards instead of full design docs; grep before reading.
- Keep CLAUDE.md, index.md and status.md tiny, since they load every session.
- No MCP servers until needed; they add tool definitions to every session.
- Subagents return summaries only; use them for reading-heavy work.
- Check `/usage` before long sessions. If limits are close, do doc, data or art-prompt work in a lighter session, or wait for reset.
- One system per session. If a session goes wrong, `/clear` and restate the step instead of arguing for many turns.
- Hooks and scripts do the checking; do not ask the model to eyeball what a script can verify.
````

- **`docs/wiki/decisions/`**: create short ADRs (each max 15 lines: Context, Decision, Consequences) for: **0001** Godot 4 + GDScript; **0002** data-driven JSON content with a condition/effect engine; **0003** direct movement with keyboard or controller (no click-to-move); **0004** open-world chunk streaming with seamless cutaway interiors; **0005** dual reputation (Trust and Influence) plus stats, skills and jobs; **0006** AI-generated art is concept reference only and is logged and disclosed; **0007** Claude Code config format notes (fill from verified docs).

### 1.8 Tools (skeletons, make them work and keep them small)

**`tools/check_all.sh`**: runs, in order, `python3 tools/validate_data.py`, `bash tools/check_gd.sh` (all .gd files), and the test command from `docs/reference/commands.md` if one is recorded. Prints one summary line: `CHECK_ALL: PASS` or `CHECK_ALL: FAIL (<which>)`, plus at most 30 lines of error details. Exits non-zero on failure.

**`tools/check_gd.sh`**: placeholder that prints "SKIP: godot check not configured" and exits 0 until Phase 2 records the verified syntax-check command.

**`tools/validate_data.py`**: skeleton that (a) loads every `*.json` under `data/`, (b) fails on parse errors, (c) fails on duplicate `id` within the same folder, (d) supports `--file <path>` for a single file, (e) has a clearly marked `TODO: schema and reference checks` per data-templates section. Output: one line per error, summary at the end.

**`tools/hooks/post_edit_check.py`**: reads the hook JSON from stdin, gets `tool_input.file_path`, runs `bash tools/check_gd.sh <file>` for `.gd` files and `python3 tools/validate_data.py --file <file>` for `data/**/*.json`, ignores everything else, prints at most 30 lines of stderr and exits with code 2 on failure (verify the exit-code convention in the hooks guide), exits 0 otherwise or if anything is not configured.

### 1.9 Misc files
- **`.gitignore`**: Godot ignores (`.godot/`, `*.import` only if you do not want them tracked: decide and note in ADR), `.claude/settings.local.json`, `CLAUDE.local.md`, OS files.
- **`ASSETS.md`**: table header: File, Type, Source, License, AI-generated, Prompt, Date, Used in.
- **`CHANGELOG.md`**: `# Changelog` with "bootstrap phase 1".
- **`data/README.md`** and **`tests/README.md`**: two-line placeholders.

### Phase 1 done when
All files exist, `bash tools/check_all.sh` prints `CHECK_ALL: PASS`, and a commit was made. Finish by listing created paths in one compact block and telling the user to `/clear` and run Phase 2.

---

## Phase 2: Godot project and verified commands

1. Confirm Godot: run `godot --version` (try `godot4 --version` if needed). Note the exact version.
2. Create the Godot 4 project (project.godot) at the repo root with: project name "UGNAYAN", 3D renderer settings suited to a stylized 2.5D game (note the choice in an ADR), an orthographic-camera-friendly default scene folder structure, and the folder tree from `docs/design/UGNAYAN_design_brief.md` section 3 (scenes, scripts, assets, data).
3. Add the **InputMap** actions listed in design brief section 3A (`move_up`, `move_down`, `move_left`, `move_right`, `run`, `interact`, `secondary`, `cancel`, `notebook`, `map`, `pause`, `zoom_in`, `zoom_out`, `photo_mode`, `time_toggle`) with the documented keyboard and controller defaults. Verify how Godot stores input actions in project.godot before writing them (use verify-api).
4. Create empty autoload skeletons registered in project settings: `EventBus`, `GameState`, `InputDevice` (script stubs with comments only).
5. Verify and record in `docs/reference/commands.md` the working commands, each tested by running it: open/run the project headless, **GDScript syntax check of a single file and of all files**, and how to run tests. Then implement `tools/check_gd.sh` with the verified syntax-check command.
6. Choose and install a test framework (GUT or gdUnit4) after checking compatibility with the installed Godot version; if installation needs the Godot editor (AssetLib), tell the user the exact manual steps and stop. Record the decision in `docs/wiki/decisions/ADR-0008-test-framework.md` and add the verified test command to `commands.md` and `tools/check_all.sh`.
7. Add one trivial passing test and one trivial `.gd` file to prove the pipeline.
8. Run `bash tools/check_all.sh`, confirm `CHECK_ALL: PASS`, update `docs/wiki/status.md`, commit.

**Phase 2 done when** the project opens, the check pipeline passes with a real syntax check and a real test, and every command in `commands.md` was actually executed.

---

## Phase 3: Spec cards (the anti-hallucination wiki)

Goal: replace long design docs with short, exact cards so later sessions load 40 lines instead of 1,000.

Run the `build-spec-card` skill for each system below. **Do them in batches of three or four, then stop and report**, to keep each session small:

1. `input-controls`, `clock-calendar`, `needs`
2. `condition-effect-engine` (data templates sections 1 and 2), `data-registry-validator`, `locations-anchors`
3. `npc-schedules`, `npc-traits-memory`, `dialogue`
4. `reputation`, `kuwaderno`, `quests-webs`
5. `stats-skills`, `jobs`, `culture-refs`
6. `world-streaming`, `interiors`, `collectibles`
7. `city-state`, `rumors`, `save-load`

After each batch: update `docs/wiki/index.md`, add open questions found, and commit. Then run the `lore-keeper` subagent once on `docs/wiki/glossary.md` for consistency.

**Phase 3 done when** every system above has a card under 60 lines, the index lists them, and open questions are recorded.

---

## 6. After bootstrap: the daily loop

```text
claude --model sonnet
/start-step 1        (approve the plan)
...implementation, review...
/finish-step 1
/clear
```

Content work: `/add-npc lola_pacing`, `/add-quest bullying_court`, `/add-skill-job food_service`, `/add-cultural-ref slipper_of_authority`.
When something breaks: `/bug-triage <symptom>`.
When an asset arrives (Flow image, pack, font): `/log-asset <path>`.

### Pro-plan habits (see docs/wiki/workflow.md)
- Opus only through the architect subagent on complex steps; everything else Sonnet or Haiku.
- `/clear` between steps; one system per session; check `/usage` before long sessions.
- Keep always-loaded files tiny and rely on spec cards.
- If you hit the limit mid-step, let the session wrap up, commit, and resume after the reset using `docs/wiki/status.md`.
