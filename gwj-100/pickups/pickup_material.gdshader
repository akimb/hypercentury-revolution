// Hologram Shader (Scanlines, Flicker and Glitch) for Godot 4
// MIT License. Copyright (c) 2026 gennai (https://gennai.itch.io)
//
// A sci-fi hologram for any mesh. Set it as Material Override. The surface glows brighter
// toward the edges (fresnel), fine scanlines run up the model in world space, a brighter
// band sweeps up every few seconds, the whole thing flickers, and now and then a horizontal
// slice of the model slips sideways for a moment (the glitch). It is additive, so it needs
// a dark background and reads best with Glow turned on.
//
// color is the tint. scan_density is the number of lines per metre and scan_speed is how fast
// they crawl. glitch_amount is how often slices slip (0 = never) and glitch_size is how far.
// intensity above 1 blooms with Glow. No textures and no screen reads, so it looks the same
// in Forward+, Mobile and Compatibility.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

group_uniforms hologram;
uniform vec4 color : source_color = vec4(0.15, 0.85, 1.0, 1.0);
// Brightness. Values above 1 bloom when Glow is on.
uniform float intensity : hint_range(0.0, 6.0) = 2.0;
// How much brighter the edges are. 0 = flat.
uniform float fresnel_power : hint_range(0.2, 6.0) = 2.0;
// Brightness of the middle of the surface compared with the edges.
uniform float core : hint_range(0.0, 1.0) = 0.25;

group_uniforms scanlines;
// Lines per metre.
uniform float scan_density : hint_range(2.0, 200.0) = 60.0;
uniform float scan_speed : hint_range(-4.0, 4.0) = 0.6;
// 0 = no lines, 1 = lines go fully dark between.
uniform float scan_strength : hint_range(0.0, 1.0) = 0.55;
// Bright band that sweeps up the model. 0 = off.
uniform float sweep : hint_range(0.0, 2.0) = 0.8;

group_uniforms glitch;
// How often slices slip sideways. 0 = never.
uniform float glitch_amount : hint_range(0.0, 1.0) = 0.25;
// Slip distance in metres.
uniform float glitch_size : hint_range(0.0, 0.5) = 0.12;
uniform float glitch_speed : hint_range(0.5, 20.0) = 6.0;
// Slices per metre.
uniform float glitch_slices : hint_range(1.0, 30.0) = 8.0;
// Brightness flicker of the whole model.
uniform float flicker : hint_range(0.0, 1.0) = 0.2;

varying vec3 v_world;
varying vec3 v_nrm;

float hg_hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float slice = floor(w.y * glitch_slices);
	float tick = floor(TIME * glitch_speed);
	float r = hg_hash(vec2(slice, tick));
	float on = step(1.0 - glitch_amount * 0.5, hg_hash(vec2(tick, 3.7)));
	float slip = (r - 0.5) * 2.0 * glitch_size * on * step(0.5, hg_hash(vec2(slice, tick + 11.0)));
	vec3 off = vec3(slip, 0.0, 0.0);
	VERTEX += inverse(mat3(MODEL_MATRIX)) * off;
	v_world = w + off;
	v_nrm = NORMAL;
}

void fragment() {
	float fres = pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), fresnel_power);
	float lines = 0.5 + 0.5 * sin(v_world.y * scan_density * 6.2832 - TIME * scan_speed * 6.2832);
	lines = mix(1.0, lines, scan_strength);
	float band = 0.0;
	if (sweep > 0.0) {
		float k = fract(TIME * 0.3);
		band = exp(-pow((fract(v_world.y * 0.25 + 0.5) - (k * 1.4 - 0.2)) * 12.0, 2.0)) * sweep;
	}
	float fl = 1.0 - flicker * hg_hash(vec2(floor(TIME * 24.0), 5.0));
	float b = (core + fres * (1.0 - core)) * lines + band * 0.8;
	ALBEDO = color.rgb * intensity * b * fl;
	ALPHA = clamp(b * fl, 0.0, 1.0);
}
