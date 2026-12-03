# Data JSON rules
- Follow docs/design/UGNAYAN_data_templates.md exactly. IDs are snake_case, unique, never reused.
- Reference other content by ID only. Player-facing text uses localization keys in data/text/en.json.
- Use the shared condition and effect language (templates sections 1, 2, 18.4).
- Run `python3 tools/validate_data.py` after every data change.
- Quest webs: every goal needs 2+ routes using different skills or stats, plus one route with no requirement. Every check has fail_forward.
