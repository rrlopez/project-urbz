# ADR-0001: Godot 4 + GDScript

## Context
UGNAYAN is a 2.5D story-driven city life sim. The design docs assume Godot 4 (CharacterBody3D, Marker3D, NavMesh) and GDScript throughout.

## Decision
Use Godot 4.x (standard build, not .NET) with typed GDScript as the only scripting language.

## Consequences
No C#/Mono dependency to install. Typed GDScript rules are enforced via .claude/rules/gdscript.md. Godot version is pinned and verified in Phase 2.
`.godot/` (editor cache) and `*.import` (generated import metadata) are gitignored: both are regenerated automatically from source assets by the editor, so tracking them only adds merge noise.
