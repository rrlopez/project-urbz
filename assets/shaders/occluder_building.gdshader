shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_opaque;
// Shared building material for every node in the `occluder_building` group
// (docs/design/UGNAYAN_world_layout.md 3.7). `fade` is a per-instance uniform
// so every building can share one Material resource while fading
// independently (OcclusionManager.gd sets it per StaticBody3D via
// GeometryInstance3D.set_instance_shader_parameter). Dithered discard keeps
// this on the opaque pipeline (no alpha blending/sorting) under the
// Compatibility renderer per ADR-0011.

// Per-instance so one shared Material resource can still show each
// building's own color (the slice's teal/red/yellow/orange palette), set at
// scene setup via GeometryInstance3D.set_instance_shader_parameter.
instance uniform vec4 albedo_color : source_color = vec4(0.7, 0.7, 0.7, 1.0);
instance uniform float fade : hint_range(0.0, 1.0) = 0.0;

// World-space Y height (meters, measured from world Y=0, i.e. ground level
// for every current occluder_building - they all sit with their base at the
// scene's ground plane) below which the building never fades, so a faded
// building still reads as a bounded footprint on the ground (the user's
// "visible footing" request, Step 21A playtest, docs/wiki/open-questions.md
// 2026-12-04). Shared (non-instance) uniform: one baseboard convention for
// every building using this material. Placeholder value to tune in
// playtest - see docs/wiki/open-questions.md.
uniform float baseboard_height : hint_range(0.0, 3.0) = 0.6;

// 4x4 Bayer dither matrix, screen-space, so the discard pattern is stable
// per-pixel across frames instead of flickering noise.
const float BAYER_4X4[16] = {
	0.0 / 16.0, 8.0 / 16.0, 2.0 / 16.0, 10.0 / 16.0,
	12.0 / 16.0, 4.0 / 16.0, 14.0 / 16.0, 6.0 / 16.0,
	3.0 / 16.0, 11.0 / 16.0, 1.0 / 16.0, 9.0 / 16.0,
	15.0 / 16.0, 7.0 / 16.0, 13.0 / 16.0, 5.0 / 16.0
};

// World-space Y of this vertex (object-space VERTEX transformed by
// MODEL_MATRIX), passed to fragment() to find the baseboard strip.
varying float world_y;

void vertex() {
	world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	ALBEDO = albedo_color.rgb;
	if (world_y > baseboard_height) {
		ivec2 screen_px = ivec2(mod(FRAGCOORD.xy, 4.0));
		float threshold = BAYER_4X4[screen_px.y * 4 + screen_px.x];
		if (fade > threshold) {
			discard;
		}
	}
}
