# ADR-0009: Rendering method (Forward+)

## Context
UGNAYAN is 2.5D: low-poly stylized 3D assets, fixed-angle orthographic camera, cel-shaded/painted look (design brief section 3). Godot 4 offers three rendering methods: Forward+ (Clustered), Mobile, Compatibility (GLES3).

## Decision
Use `forward_plus` (Godot's default for desktop). It has the best shader/lighting feature set for a stylized cel-shaded look and the project targets desktop first (Steam later, per section 3). Revisit if a Mobile/Deck export needs the Mobile renderer instead.

## Consequences
Set in `project.godot` under `[rendering] renderer/rendering_method="forward_plus"`. No mobile/low-end GPU support guaranteed yet; add a Mobile-renderer export profile later if needed.
