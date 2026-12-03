# ADR-0011: Rendering method (Compatibility)

## Context
Web export (Godot 4.7) only supports the Compatibility rendering method; Forward+ and Mobile are not available on the web platform, and Godot does not yet support WebGPU (verified 2026-12-03, see docs/reference/godot-api-notes.md). UGNAYAN's visual target is stylized 2.5D: low-poly assets, fixed-angle orthographic camera, a painted/cel-shaded look (design brief section 3) — this does not depend on Forward+-only features (SDFGI, VoxelGI, SSR, volumetric fog, decals, directional PCSS, SSS).

## Decision
Switch the whole project to the Compatibility renderer (`renderer/rendering_method="gl_compatibility"` in `project.godot`, verified 2026-12-03). One renderer for desktop and web avoids maintaining two visual profiles.

## Consequences
- No SDFGI, VoxelGI, screen-space reflections, volumetric fog, decals, sub-surface scattering, or directional-light PCSS anywhere in the project, desktop included.
- Signage, wall art and similar flourishes that might have used decals must be built as textured meshes (mesh-based murals) instead.
- Cel-shaded lighting must be authored through custom spatial shaders (toon-band `light()` functions), not through features Compatibility drops.
- Web export remains a vertical-slice-only build (see docs/wiki/decisions/ADR-0009-renderer-choice.md, now superseded by this ADR).

## Supersedes
docs/wiki/decisions/ADR-0009-renderer-choice.md (Forward+ decision).
