# Playtest script: main menu to the Barangay Meeting

Goal: a friend who has never seen the project plays from the main menu, unaided, to the Barangay Meeting (`barangay_meeting` scripted event, Step 18) — Prompt 20's acceptance test.

## Before the session
- Give them a build with `run/main_scene` set to the main menu (already the project default).
- Tell them where saves live: `user://` (see `OS.get_user_data_dir()`, printable from the F1 debug panel if they ask; not something they need to find themselves).
- Have them keep this document, or at least the "What to tell the tester" script, open so they can re-read it mid-session if they forget.

## What to tell the tester
- "Play goal-free. There's no tutorial text beyond a few on-screen prompts — just explore, and try to reach the Barangay Meeting however makes sense to you."
- "Think out loud as you play: what you're trying to do, what you expect to happen, what confuses you."
- "If anything looks or feels broken, or just odd, press F8. That saves a bug report file; you don't need to describe it in detail, just press F8 and keep going."
- "There's no wrong way to play this session. If you get stuck, say so out loud and keep trying a bit before asking for help."

## What to watch (do not say this part out loud to the tester)
- **Stuck points**: where do they pause, backtrack, or visibly hesitate? Note the moment and what was on screen.
- **Ignored prompts**: does the tutorial prompt (bottom of screen) go unread or unacted-on for a long time?
- **Needs crises**: do any of the six need bars hit critical (flashing) before they notice or react?
- **Kuwaderno use**: do they open it unprompted, or only after the tutorial prompt tells them to? Do they revisit it later on their own?
- **Route picked**: which path do they take toward/through Act 1's quest web (`web_act1_clearance`) and the `bullying_court` side quest, if they find it at all?
- **Time to meeting**: rough playtime from New Game to the Barangay Meeting actually triggering.
- Any F8 presses: note what was on screen right before each one, for later cross-reference against `bug_report_<unix_time>.txt`.

## After the session: 8 questions
1. In your own words, what was the city (Santa Luningning) about?
2. What confused you, and when?
3. Which route did you end up taking through the main quest, and why did you pick it over the alternatives (if you noticed there were alternatives)?
4. Did your needs (hunger, energy, etc.) feel fair to manage, or did they drain too fast/slow?
5. Did the Kuwaderno (notebook) actually help you keep track of things? When did you open it, and why?
6. What was the funniest moment?
7. Was there any moment that felt off, or like it leaned on a stereotype?
8. Would you keep playing past this point?
