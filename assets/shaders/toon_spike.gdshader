shader_type spatial;

uniform vec4 albedo_color : source_color = vec4(1.0, 0.85, 0.6, 1.0);
uniform float band_high_threshold : hint_range(0.0, 1.0) = 0.6;
uniform float band_mid_threshold : hint_range(0.0, 1.0) = 0.25;
uniform float band_high_level : hint_range(0.0, 1.0) = 1.0;
uniform float band_mid_level : hint_range(0.0, 1.0) = 0.6;
uniform float band_low_level : hint_range(0.0, 1.0) = 0.3;
uniform float rim_amount : hint_range(0.0, 1.0) = 0.3;
uniform float rim_power : hint_range(0.1, 8.0) = 2.0;
uniform vec3 rim_color : source_color = vec3(1.0, 1.0, 1.0);

void fragment() {
	ALBEDO = albedo_color.rgb;
}

void light() {
	float ndotl = dot(NORMAL, LIGHT);
	float band = band_low_level;
	if (ndotl > band_high_threshold) {
		band = band_high_level;
	} else if (ndotl > band_mid_threshold) {
		band = band_mid_level;
	}
	DIFFUSE_LIGHT += band * ALBEDO * LIGHT_COLOR * ATTENUATION;

	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power) * rim_amount;
	DIFFUSE_LIGHT += rim * rim_color * LIGHT_COLOR * ATTENUATION;
}
