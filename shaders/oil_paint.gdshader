// Oil-portrait post-process for the character portrait camera.
// A generalised Kuwahara filter flattens the render into paint patches; then
// directional brush strokes, impasto relief, a canvas weave, a varnish grade
// and a vignette are laid over it. Put it on a quad that fills the camera view.
shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled, shadows_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform int radius : hint_range(1, 8) = 6;            // paint patch size in pixels
uniform float stroke_strength : hint_range(0.0, 1.0) = 0.35;
uniform float stroke_scale = 0.9;                      // stroke length in screen space
uniform float impasto : hint_range(0.0, 1.0) = 0.12;
uniform float mottle : hint_range(0.0, 1.0) = 0.5;     // cloudy, uneven ground like a painted backdrop
uniform float canvas : hint_range(0.0, 1.0) = 0.18;
uniform float varnish : hint_range(0.0, 1.0) = 0.6;   // warm amber grade
uniform float vignette : hint_range(0.0, 1.0) = 0.55;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);   // a 1x1 quad becomes the full screen
}

vec3 kuwahara(vec2 uv, vec2 px) {
	vec3 m[4]; vec3 s[4];
	for (int k = 0; k < 4; k++) { m[k] = vec3(0.0); s[k] = vec3(0.0); }
	for (int j = -radius; j <= radius; j++) {
		for (int i = -radius; i <= radius; i++) {
			vec3 c = textureLod(screen_tex, uv + vec2(float(i), float(j)) * px, 0.0).rgb;
			vec3 c2 = c * c;
			if (i <= 0 && j <= 0) { m[0] += c; s[0] += c2; }
			if (i >= 0 && j <= 0) { m[1] += c; s[1] += c2; }
			if (i <= 0 && j >= 0) { m[2] += c; s[2] += c2; }
			if (i >= 0 && j >= 0) { m[3] += c; s[3] += c2; }
		}
	}
	float n = float((radius + 1) * (radius + 1));
	float best = 1e9; vec3 outc = vec3(0.0);
	for (int k = 0; k < 4; k++) {
		vec3 mu = m[k] / n;
		vec3 var = abs(s[k] / n - mu * mu);
		float v = var.r + var.g + var.b;
		if (v < best) { best = v; outc = mu; }
	}
	return outc;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = 1.0 / VIEWPORT_SIZE;
	// Brush direction follows the image: strokes run along edges, not across them.
	float gx = lum(textureLod(screen_tex, uv + vec2(px.x * 2.0, 0), 1.0).rgb) - lum(textureLod(screen_tex, uv - vec2(px.x * 2.0, 0), 1.0).rgb);
	float gy = lum(textureLod(screen_tex, uv + vec2(0, px.y * 2.0), 1.0).rgb) - lum(textureLod(screen_tex, uv - vec2(0, px.y * 2.0), 1.0).rgb);
	// Where the image is flat, let a slow noise field set the brush direction,
	// so backgrounds get loose crossing strokes instead of parallel streaks.
	float ang = noise(uv * 3.0) * 6.2831 + noise(uv * 9.0 + 3.1) * 1.5;
	vec2 field = vec2(cos(ang), sin(ang));
	vec2 grad = vec2(-gy, gx);
	float edge = smoothstep(0.01, 0.06, length(grad));
	vec2 along = normalize(mix(field, normalize(grad + 1e-5), edge));
	vec2 across = vec2(-along.y, along.x);
	vec2 p = uv * VIEWPORT_SIZE / 11.0;
	float stroke = noise(vec2(dot(p, across) * 1.0, dot(p, along) * 0.22 / stroke_scale));
	// Smear the sample a little along the stroke.
	vec2 wob = along * (stroke - 0.5) * px * 6.0;
	vec3 col = kuwahara(uv + wob, px);
	// Paint strokes and impasto: light catches the ridges from the upper left.
	float ridge = noise(vec2(dot(p, across) * 1.6, dot(p, along) * 0.35 / stroke_scale) + 17.0);
	col *= 1.0 + (stroke - 0.5) * 0.18 * stroke_strength;
	float hx = ridge - noise(vec2(dot(p + vec2(0.6, 0), across) * 1.6, dot(p + vec2(0.6, 0), along) * 0.35 / stroke_scale) + 17.0);
	float hy = ridge - noise(vec2(dot(p + vec2(0, 0.6), across) * 1.6, dot(p + vec2(0, 0.6), along) * 0.35 / stroke_scale) + 17.0);
	col += (hx + hy) * 0.25 * impasto;
	// Mottled ground: slow, uneven lightness, strongest in the dark backdrop.
	float m = noise(uv * 3.5 + 1.7) * 0.6 + noise(uv * 9.0 + 5.3) * 0.4;
	float dark = 1.0 - smoothstep(0.05, 0.3, lum(col));
	col *= 1.0 + (m - 0.5) * mottle * (0.25 + 0.9 * dark);
	col += vec3(0.05, 0.035, 0.015) * mottle * dark * m;
	// Canvas weave.
	vec2 w = uv * VIEWPORT_SIZE / 2.5;
	float weave = (sin(w.x * 3.14159) * sin(w.y * 3.14159)) * 0.5 + 0.5;
	col *= 1.0 - canvas * 0.12 + weave * canvas * 0.12;
	// Varnish: warm the lights, deepen and brown the shadows, lift the blacks a little.
	float l = lum(col);
	vec3 warm = col * vec3(1.06, 1.0, 0.86);
	vec3 shadow = mix(vec3(0.10, 0.07, 0.05), col, smoothstep(0.0, 0.45, l));
	col = mix(col, mix(shadow, warm, smoothstep(0.2, 0.8, l)), varnish);
	col = pow(col, vec3(0.95));
	// Vignette like a portrait in a dark gallery.
	vec2 q = uv - 0.5;
	col *= 1.0 - vignette * smoothstep(0.25, 0.85, length(q * vec2(1.1, 0.9)));
	ALBEDO = clamp(col, 0.0, 1.0);
}
