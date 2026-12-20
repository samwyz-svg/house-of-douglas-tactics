// Voxel world material (also used by the ground and hedges around the map). UV.x picks the look:
//   0      flat vertex colour (no texture)
//   1..2   ground: sand, blended toward the dry-scrub ground as UV.x -> 2;
//          UV.y blends toward trampled sand (tracks, camp ground)
//   10     hedge / scrub: thorn branches, sampled three ways (triplanar)
//   20     timber        21  sacking / sandbags      22  iron      23  stone, mud brick
// COLOR carries shading and the material tint.
// Textures: ChatGPT's Tofrek set (art/tofrek/) mixed with CC0 photo scans from
// Poly Haven (art/thirdparty/polyhaven/, see CREDITS.md), with their normal maps.
// Ground layers: two sands mixed by broad noise, gravel patches, dry rocky
// ground under the scrub, trampled sand on tracks, bare rock on steep slopes.
shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform sampler2D tex_sand : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_trampled : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_dry_scrub : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_hedge : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D ph_sand : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D ph_sand_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D ph_gravel : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D ph_gravel_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D ph_rocky : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D ph_rocky_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D ph_tracks : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D ph_rock : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D ph_rock_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D ph_wood : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D ph_wood_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D ph_hessian : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D ph_hessian_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D ph_rust : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D ph_rust_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float ground_tile_m = 5.0;
uniform float scan_tile_m = 3.5;
uniform float hedge_tile_m = 1.5;
uniform vec3 sand_tint : source_color = vec3(0.86, 0.74, 0.56);
uniform float ground_saturation = 0.95;
uniform float normal_strength = 0.8;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		s += vnoise(p) * a;
		p = p * 2.03 + vec2(17.1, 9.7);
		a *= 0.5;
	}
	return s;
}

vec3 desat(vec3 c, float s) {
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	return mix(vec3(l), c, s);
}

// Normal-map xy (OpenGL convention) as a world-space tilt in a face plane.
vec3 nmap(sampler2D t, vec2 uv) {
	vec2 n = texture(t, uv).rg * 2.0 - 1.0;
	return vec3(n, 0.0);
}

// Box faces: the plane a fragment lies in, its uv and the two world axes.
void face(vec3 p, vec3 n, out vec2 uv, out vec3 tu, out vec3 tv) {
	vec3 a = abs(n);
	if (a.y > a.x && a.y > a.z) {
		uv = p.xz; tu = vec3(1, 0, 0); tv = vec3(0, 0, 1);
	} else if (a.x > a.z) {
		uv = vec2(p.z, -p.y); tu = vec3(0, 0, 1); tv = vec3(0, -1, 0);
	} else {
		uv = vec2(p.x, -p.y); tu = vec3(1, 0, 0); tv = vec3(0, -1, 0);
	}
}

vec3 triplanar(sampler2D t, vec3 p, vec3 n, float tile) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z);
	vec3 a = texture(t, p.zy / tile).rgb;
	vec3 b = texture(t, p.xz / tile).rgb;
	vec3 c = texture(t, p.xy / tile).rgb;
	return a * w.x + b * w.y + c * w.z;
}

// Two samples at unrelated scales and offsets, mixed by noise: hides repeats.
vec3 untiled(sampler2D t, vec2 g, float k) {
	vec3 a = texture(t, g).rgb;
	vec3 b = texture(t, g * 0.43 + vec2(0.31, 0.77)).rgb;
	return mix(a, b, smoothstep(0.3, 0.7, vnoise(g * 0.9 + k)));
}

void fragment() {
	float slot = UV.x;
	vec3 n = normalize(wnrm);
	vec3 col;
	vec3 wn = n;
	float dist = -VERTEX.z;
	float near = 1.0 - smoothstep(40.0, 140.0, dist);
	if (slot < 0.5) {
		col = COLOR.rgb;
	} else if (slot < 2.5) {
		vec2 xz = wpos.xz;
		vec2 g = xz / ground_tile_m;
		vec2 s = xz / scan_tile_m;
		float scrub = clamp(slot - 1.0, 0.0, 1.0);
		float tramp = clamp(UV.y, 0.0, 1.0);
		// Sand: ChatGPT's sand and the scanned sand, mixed in broad patches.
		vec3 sand_a = desat(untiled(tex_sand, g, 0.0), ground_saturation);
		vec3 sand_b = desat(untiled(ph_sand, s * 0.8, 5.0), 0.6) * sand_tint;
		float patch = smoothstep(0.35, 0.65, fbm(xz * 0.025));
		vec3 base = mix(sand_a, sand_b, patch * 0.7 + 0.15);
		vec3 tilt = nmap(ph_sand_n, s * 0.8) * 0.6;
		// Gravel patches.
		float gravel = smoothstep(0.5, 0.62, fbm(xz * 0.05 + vec2(40.0, 3.0))) * (1.0 - scrub) * (1.0 - tramp * 0.8);
		vec3 grav = desat(untiled(ph_gravel, s, 9.0), 0.7) * 1.15;
		base = mix(base, grav, gravel);
		tilt = mix(tilt, nmap(ph_gravel_n, s), gravel);
		// Trampled sand: ChatGPT's trampled texture and the scanned footprint sand.
		vec3 tr = mix(desat(untiled(tex_trampled, g * 0.9 + vec2(0.37, 0.11), 3.0), ground_saturation),
			desat(texture(ph_tracks, s * 0.6).rgb, 0.3) * vec3(1.12, 1.0, 0.86), 0.45);
		base = mix(base, tr, tramp);
		// Under the scrub: dry, stony ground with leaf litter.
		vec3 sc = mix(desat(untiled(tex_dry_scrub, g * 0.8 + vec2(0.71, 0.29), 7.0), ground_saturation),
			desat(untiled(ph_rocky, s, 11.0), 0.75), 0.5);
		base = mix(base, sc, scrub);
		tilt = mix(tilt, nmap(ph_rocky_n, s), scrub);
		// Bare rock on steep slopes (the hills on the horizon).
		float steep = smoothstep(0.86, 0.7, n.y);
		vec3 rock = desat(triplanar(ph_rock, wpos, n, 9.0), 0.6) * vec3(0.78, 0.66, 0.54);
		base = mix(base, rock, steep);
		// Broad light and dark drift so the plain is not one flat colour.
		base *= 0.8 + 0.34 * fbm(xz * 0.011 + vec2(3.0, 8.0));
		col = base * COLOR.rgb;
		wn = normalize(n + (vec3(1, 0, 0) * tilt.x + vec3(0, 0, -1) * tilt.y) * normal_strength * near * (1.0 - steep));
	} else if (slot < 15.0) {
		col = triplanar(tex_hedge, wpos, n, hedge_tile_m) * COLOR.rgb;
	} else {
		vec2 uv;
		vec3 tu;
		vec3 tv;
		face(wpos, n, uv, tu, tv);
		vec3 tilt = vec3(0.0);
		if (slot < 20.5) {
			// Timber: weathered planks, running along the longer side.
			vec2 q = abs(n.y) > 0.5 ? uv : uv.yx;
			col = texture(ph_wood, q * 0.9).rgb * 1.6;
			tilt = nmap(ph_wood_n, q * 0.9);
			tilt = abs(n.y) > 0.5 ? tilt : tilt.yxz;
		} else if (slot < 21.5) {
			// Sacking: hessian weave with a darker seam every bag course (25 cm).
			float course = fract(wpos.y * 4.0 + vnoise(uv * 2.0) * 0.3);
			float seam = smoothstep(0.0, 0.12, course) * smoothstep(1.0, 0.85, course);
			col = texture(ph_hessian, uv * 1.2).rgb * (0.72 + 0.28 * seam) * 1.15;
			col = mix(col, sand_tint * 0.9, clamp(n.y, 0.0, 1.0) * 0.3);
			tilt = nmap(ph_hessian_n, uv * 1.2);
		} else if (slot < 22.5) {
			// Iron: rusted sheet.
			col = texture(ph_rust, uv * 0.7).rgb;
			tilt = nmap(ph_rust_n, uv * 0.7);
		} else {
			col = texture(ph_rock, uv * 0.6).rgb * 1.05;
			tilt = nmap(ph_rock_n, uv * 0.6);
		}
		col *= COLOR.rgb;
		wn = normalize(n + (tu * tilt.x - tv * tilt.y) * normal_strength * near);
	}
	ALBEDO = col;
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	ROUGHNESS = 1.0;
}
