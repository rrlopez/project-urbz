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
