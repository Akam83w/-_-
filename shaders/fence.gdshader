shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never, shadows_disabled;
// Chain-link fence drawn analytically so it stays clean at a distance.
uniform vec3 wire : source_color = vec3(0.45, 0.5, 0.55);
uniform float opacity = 0.55;
uniform float cell = 0.22;
varying vec2 uv_m;
void vertex() { vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; uv_m = vec2(w.x + w.z, w.y); }
void fragment() {
	vec2 d = vec2(uv_m.x + uv_m.y, uv_m.x - uv_m.y) / cell;
	vec2 f = abs(fract(d) - 0.5);
	vec2 aa = fwidth(d);
	float lw = 0.055;
	vec2 l = smoothstep(0.5 - lw - aa, 0.5 - lw + aa, f);
	float a = max(l.x, l.y);
	float far_fade = clamp(max(aa.x, aa.y) * 2.5 - 0.3, 0.0, 1.0);
	ALBEDO = wire;
	ALPHA = mix(a, 0.14, far_fade) * opacity;
}
