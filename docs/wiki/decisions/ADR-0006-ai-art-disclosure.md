# ADR-0006: AI-generated art is concept reference only and is logged and disclosed

## Context
docs/design/UGNAYAN_art_bible_for_google_flow.md is written as prompts for Google Flow (an AI image/video tool). Original IP and legal/ethical sourcing are hard requirements.

## Decision
AI-generated images (via Google Flow or similar) are used only as concept reference during development, not shipped as final assets without review. Every external or AI-generated asset is logged in ASSETS.md (file, source/tool, license, AI-generated yes/no + tool, prompt, date, where used) via the log-asset skill.

## Consequences
No asset ships with an unknown license ("UNKNOWN: do not ship" + open question). AI-generation is always disclosed, never presented as original art without note.
