shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_back, blend_mix;
// Flat tinted silhouette drawn through an occluding building while a
// tracked character is occluded (docs/design/UGNAYAN_world_layout.md 3.7).
// Applied as a character's GeometryInstance3D.material_overlay, toggled
// visible only on frames that character is occluded; `depth_test_disabled`
// makes it draw over the building regardless of depth.

instance uniform vec4 tint_color : source_color = vec4(1.0, 1.0, 1.0, 0.6);

void fragment() {
	ALBEDO = tint_color.rgb;
	ALPHA = tint_color.a;
}
