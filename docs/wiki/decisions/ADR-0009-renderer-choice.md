# ADR-0009: Rendering method (Forward+)

**Superseded by [ADR-0011](ADR-0011-compatibility-renderer.md)**: the whole project now uses the Compatibility renderer.

## Context
UGNAYAN is 2.5D: low-poly stylized 3D assets, fixed-angle orthographic camera, cel-shaded/painted look (design brief section 3). Godot 4 offers three rendering methods: Forward+ (Clustered), Mobile, Compatibility (GLES3).

## Decision
Use `forward_plus` (Godot's default for desktop). It has the best shader/lighting feature set for a stylized cel-shaded look and the project targets desktop first (Steam later, per section 3). Revisit if a Mobile/Deck export needs the Mobile renderer instead.

## Consequences
Set in `project.godot` under `[rendering] renderer/rendering_method="forward_plus"`. No mobile/low-end GPU support guaranteed yet; add a Mobile-renderer export profile later if needed.

- Web export implication (verified 2026-12-03, Godot 4.7 docs, https://docs.godotengine.org/en/4.7/tutorials/rendering/renderers.html and https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_web.html): Forward+ and Mobile are not supported on the web platform; Compatibility (WebGL 2) is the only choice, and Godot does not support WebGPU yet. A browser demo cannot use `forward_plus` as-is. Compatibility lacks SDFGI, VoxelGI, SSR, volumetric fog, decals, SSS, and directional PCSS (see api notes).
- Scope is ambiguous: this ADR does not say whether it covers web. It is flagged for the user to decide. Options to consider: (a) keep Forward+ for desktop and add a separate web-light profile that uses Compatibility (design doc `UGNAYAN_world_layout.md` section 3.6 already asks for a web-light flag); (b) switch the whole project to Compatibility. The decision above is unchanged pending the user's call.
