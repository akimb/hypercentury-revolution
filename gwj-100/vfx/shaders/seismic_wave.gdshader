shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform float radius = 1.0;
uniform float height = 1.0;
uniform float thickness = 0.12;
uniform float lean = 0.35;
uniform float fade : hint_range(0.0, 1.0) = 1.0;

uniform vec4 color : source_color = vec4(0.25, 0.6, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.85, 0.95, 1.0, 1.0);
uniform float spikes = 36.0;
uniform float jaggedness : hint_range(0.0, 1.0) = 0.5;
uniform float refraction = 0.03;

uniform float mesh_ring_radius = 0.95;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;

varying float v_h;
varying float v_ang;

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

void vertex() {
	vec2 dir = normalize(VERTEX.xz);
	vec3 off = VERTEX - vec3(dir.x, 0.0, dir.y) * mesh_ring_radius;
	float a = atan(off.y, dot(off.xz, dir));
	float s = sin(a);
	float c = cos(a);

	float h = s * 0.5 + 0.5;
	float r = radius + c * thickness * (1.0 - h) + h * h * lean * height;
	VERTEX = vec3(dir.x * r, h * height - 0.05, dir.y * r);
	NORMAL = normalize(vec3(dir.x * c, s * 0.5, dir.y * c));

	v_h = h;
	v_ang = atan(dir.y, dir.x) / TAU + 0.5;
}

void fragment() {
	float x = v_ang * spikes;
	float i = floor(x);
	float spike = 1.0 - abs(fract(x) * 2.0 - 1.0);
	float tip = 1.0 - jaggedness * (1.0 - spike * mix(0.15, 1.0, hash(i)));
	float cut = smoothstep(tip, tip - 0.06, v_h) * smoothstep(0.0, 0.12, v_h);

	float fres = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
	float edge = smoothstep(tip - 0.3, tip, v_h);
	float glow = clamp(0.15 + fres * 0.6 + edge * 0.8, 0.0, 1.0);

	vec2 suv = SCREEN_UV + NORMAL.xy * refraction * fade;
	vec3 bg = texture(screen_tex, suv).rgb;
	vec3 col = mix(color.rgb, edge_color.rgb, edge * 0.7 + fres * 0.3);

	ALBEDO = mix(bg, col, glow * fade);
	ALPHA = cut * fade;
}
