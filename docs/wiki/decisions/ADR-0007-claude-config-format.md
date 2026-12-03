# ADR-0007: Claude Code config format notes

## Context
BOOTSTRAP.md's templates for agents/skills/hooks/settings predate a docs check. Fetched code.claude.com/docs/en/{sub-agents,skills,hooks-guide,features-overview}.md on 2026-12-03 to confirm.

## Decision
Keep BOOTSTRAP.md's templates as written (they are a valid subset of the real schema) and note where the real schema is broader, in case later phases need the extra fields:

- **Subagents** (`.claude/agents/<name>.md`): only `name` + `description` are required. `tools` accepts a comma-separated string (used here) or a YAML list; omitting it inherits all tools. `model` also accepts `fable` or a full model ID, besides `opus`/`sonnet`/`haiku`/`inherit`. `name` must not contain `:`.
- **Skills** (`.claude/skills/<name>/SKILL.md`): only `description` is recommended, not required; `name` defaults to the folder name. `allowed-tools`, `disallowed-tools`, `model`, `context`, `arguments`, etc. are additional optional fields, not used here yet.
- **Hooks**: the `PostToolUse` shape (`hooks.PostToolUse[]` = `{matcher, hooks:[{type:"command",command}]}`) matches current docs exactly. Exit code 2 writes stderr back to Claude as feedback for PreToolUse/PostToolUse-style events; this is confirmed for our `Write|Edit` PostToolUse hook use case.
- **Permissions**: `allow`/`ask`/`deny` string-array shape matches; evaluation order is deny, then ask, then allow (first match wins regardless of specificity).

## Consequences
No changes needed to the Phase 1 templates. Future skills/agents may use the extra fields (e.g. `allowed-tools`) if a need arises.
