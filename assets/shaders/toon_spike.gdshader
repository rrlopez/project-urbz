shader_type spatial;

uniform vec4 albedo_color : source_color = vec4(1.0, 0.85, 0.6, 1.0);
uniform float band_high_threshold : hint_range(0.0, 1.0) = 0.6;
uniform float band_mid_threshold : hint_range(0.0, 1.0) = 0.25;
uniform float band_high_level : hint_range(0.0, 1.0) = 1.0;
uniform float band_mid_level : hint_range(0.0, 1.0) = 0.6;
uniform float band_low_level : hint_range(0.0, 1.0) = 0.3;
uniform vec3 shadow_tint_color : source_color = vec3(0.149, 0.196, 0.357);
uniform float shadow_tint_strength : hint_range(0.0, 1.0) = 0.35;
uniform float rim_strength : hint_range(0.0, 1.0) = 0.25;
uniform float rim_power : hint_range(0.1, 8.0) = 2.0;
uniform vec3 rim_color : source_color = vec3(1.0, 1.0, 1.0);

void fragment() {
	ALBEDO = albedo_color.rgb;
}

void light() {
	float ndotl = dot(NORMAL, LIGHT);
	float band_level;
	vec3 band_color;
	bool is_lit;
	if (ndotl > band_high_threshold) {
		band_level = band_high_level;
		band_color = ALBEDO;
		is_lit = true;
	} else if (ndotl > band_mid_threshold) {
		band_level = band_mid_level;
		band_color = ALBEDO;
		is_lit = true;
	} else {
		band_level = band_low_level;
		band_color = mix(ALBEDO, shadow_tint_color, shadow_tint_strength);
		is_lit = false;
	}
	DIFFUSE_LIGHT += band_level * band_color * LIGHT_COLOR * ATTENUATION;

	if (is_lit) {
		float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power) * rim_strength;
		DIFFUSE_LIGHT += rim * rim_color * LIGHT_COLOR * ATTENUATION;
	}
}
