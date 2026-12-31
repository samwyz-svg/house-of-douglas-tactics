shader_type spatial;
// The campaign map's ground: a flat sheet lifted to the real heights, one sample for
// each corner of the sheet.
uniform sampler2D heights : filter_nearest, repeat_disable;
uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 samples;            // corners across and down
uniform float spacing;           // miles between them

float lift(ivec2 p) {
	return texelFetch(heights, clamp(p, ivec2(0), ivec2(samples) - 1), 0).r;
}

void vertex() {
	ivec2 p = ivec2(round(UV * (samples - 1.0)));
	VERTEX.y = lift(p);
	NORMAL = normalize(vec3(lift(p - ivec2(1, 0)) - lift(p + ivec2(1, 0)), 2.0 * spacing, lift(p - ivec2(0, 1)) - lift(p + ivec2(0, 1))));
}

void fragment() {
	ALBEDO = texture(picture, UV).rgb;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
