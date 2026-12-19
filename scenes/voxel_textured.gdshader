// Voxel world material. UV.x picks the look per vertex:
//   0      flat vertex colour (no texture)
//   1..2   ground: sand, blended toward the dry-scrub ground as UV.x -> 2;
//          UV.y blends toward trampled sand
//   10     hedge / scrub: thorn branches, sampled three ways (triplanar)
// COLOR carries shading (and a tint for textured vertices).
shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform sampler2D tex_sand : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_trampled : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_dry_scrub : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_hedge : source_color, filter_linear_mipmap, repeat_enable;
uniform float ground_tile_m = 5.0;
uniform float hedge_tile_m = 1.5;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 triplanar(sampler2D t, vec3 p, vec3 n, float tile) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z);
	vec3 a = texture(t, p.zy / tile).rgb;
	vec3 b = texture(t, p.xz / tile).rgb;
	vec3 c = texture(t, p.xy / tile).rgb;
	return a * w.x + b * w.y + c * w.z;
}

void fragment() {
	float slot = UV.x;
	vec3 col;
	if (slot < 0.5) {
		col = COLOR.rgb;
	} else if (slot < 2.5) {
		vec2 g = wpos.xz / ground_tile_m;
		vec3 sand = texture(tex_sand, g).rgb;
		vec3 tramp = texture(tex_trampled, g * 0.9 + vec2(0.37, 0.11)).rgb;
		vec3 scrub = texture(tex_dry_scrub, g * 0.8 + vec2(0.71, 0.29)).rgb;
		vec3 base = mix(sand, tramp, clamp(UV.y, 0.0, 1.0));
		base = mix(base, scrub, clamp(slot - 1.0, 0.0, 1.0));
		col = base * COLOR.rgb;
	} else {
		col = triplanar(tex_hedge, wpos, wnrm, hedge_tile_m) * COLOR.rgb;
	}
	ALBEDO = col;
	ROUGHNESS = 1.0;
}
