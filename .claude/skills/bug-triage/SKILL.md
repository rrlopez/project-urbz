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
