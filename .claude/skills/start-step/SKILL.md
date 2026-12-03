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
