---
name: finish-step
description: Close a build step: run checks, update wiki, changelog and status, commit. Invoke as /finish-step N.
---
Step: $ARGUMENTS
1. Run `bash tools/check_all.sh`. If it fails, fix (max 2 attempts) or report the exact error.
2. Update docs/wiki/status.md (keep under 40 lines), add one line to CHANGELOG.md, update affected spec cards (Interfaces section) and docs/wiki/open-questions.md.
3. `git add -A` and commit with message "step N: <summary>".
4. Tell the user: run /clear before the next step.
