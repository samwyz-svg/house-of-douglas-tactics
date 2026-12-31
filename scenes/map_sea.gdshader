shader_type spatial;
// The sea on the campaign map. The colour of shallow and deep comes from the ground
// picture; on top lie a mirror picture of the shore, small waves and the sun's glitter.
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D cover : filter_linear, repeat_disable;       // red is sea
uniform sampler2D mirror : source_color, filter_linear, repeat_disable;
uniform sampler2D waves : filter_linear_mipmap, repeat_enable; // a normal map
uniform float mirrored = 1.0;                                  // 0 turns the mirror off
uniform vec4 sky : source_color = vec4(0.62, 0.72, 0.78, 1.0);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float sea = texture(cover, UV).r;
	vec2 a = texture(waves, world.xz * 0.11 + TIME * vec2(0.006, 0.004)).xy;
	vec2 b = texture(waves, world.zx * 0.23 - TIME * vec2(0.009, 0.005)).xy;
	vec2 tilt = a + b - 1.0;
	float grazing = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float shine = mix(0.16, 0.85, pow(grazing, 2.2));
	// the mirror camera looks up from below, so its picture is upside down
	vec3 seen = texture(mirror, vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + tilt * 0.018).rgb;
	vec3 water = texture(picture, UV + tilt * 0.0006).rgb;
	float foam = smoothstep(0.5, 0.62, sea) * (1.0 - smoothstep(0.66, 0.92, sea + tilt.x * 0.12));
	ALBEDO = water * (1.0 - shine) + vec3(0.35) * foam;
	EMISSION = mix(sky.rgb, seen, mirrored) * shine * 0.75;
	NORMAL_MAP = vec3(0.5 + tilt * 0.5, 1.0);
	NORMAL_MAP_DEPTH = 0.6;
	ROUGHNESS = 0.22;
	SPECULAR = 0.5;
	ALPHA = smoothstep(0.45, 0.6, sea);
}
