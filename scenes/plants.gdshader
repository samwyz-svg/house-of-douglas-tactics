shader_type spatial;
// Plant cards (art/plants): cut-out twigs and blades, seen from both sides, tinted per plant.
render_mode cull_disabled, specular_disabled;

uniform sampler2D albedo : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

void fragment() {
	vec4 t = texture(albedo, UV, -0.8);
	ALBEDO = t.rgb * COLOR.rgb;
	ROUGHNESS = 1.0;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	// The cards carry the light of the whole plant, so their backs are lit the same.
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
