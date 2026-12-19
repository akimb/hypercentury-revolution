// lumpy toon fireball, hard colour bands, halftone dots in the dark parts
// and holes that eat through it at the end. all the colours come from one colour
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.42, 0.16, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float lumps = 0.45;
uniform float noise_scale = 2.2;
uniform float dot_size = 5.0;

varying vec3 pos;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(hash(i), hash(i + vec3(1.0, 0.0, 0.0)), f.x);
	float b = mix(hash(i + vec3(0.0, 1.0, 0.0)), hash(i + vec3(1.0, 1.0, 0.0)), f.x);
	float c = mix(hash(i + vec3(0.0, 0.0, 1.0)), hash(i + vec3(1.0, 0.0, 1.0)), f.x);
	float d = mix(hash(i + vec3(0.0, 1.0, 1.0)), hash(i + vec3(1.0, 1.0, 1.0)), f.x);
	return mix(mix(a, b, f.y), mix(c, d, f.y), f.z);
}

float fbm(vec3 p) {
	return noise(p) * 0.65 + noise(p * 2.3) * 0.35;
}

void vertex() {
	pos = VERTEX;
	float n = fbm(VERTEX * noise_scale + vec3(0.0, -progress * 1.5, 0.0));
	VERTEX += NORMAL * (n - 0.3) * lumps;
}

void fragment() {
	float n = fbm(pos * noise_scale * 1.8 + vec3(0.0, -progress * 3.0, 0.0));

	float gone = smoothstep(0.45, 1.0, progress) * 1.1;
	if (n < gone) {
		discard;
	}

	float lit = dot(NORMAL, normalize(vec3(-0.4, 0.8, 0.45))) * 0.5 + 0.5;
	float facing = dot(NORMAL, VIEW);
	float heat = lit * 0.5 + facing * 0.5 + n * 0.35 - progress * 1.0;
	// white flash for the first few frames
	heat += 1.0 - smoothstep(0.0, 0.12, progress);

	vec3 smoke = mix(color.rgb, vec3(0.15, 0.12, 0.18), 0.8);
	vec3 col = smoke;
	if (heat > 1.0) {
		col = mix(color.rgb, vec3(1.0), 0.85);
	} else if (heat > 0.75) {
		col = mix(color.rgb, vec3(1.0), 0.45);
	} else if (heat > 0.45) {
		col = color.rgb;
	} else if (heat > 0.15) {
		col = color.rgb * 0.5;
	}

	// same halftone as the toon shader, dots get bigger the darker it is
	float s = clamp((0.6 - heat) / 0.6, 0.0, 1.0);
	vec2 q = mat2(vec2(0.707, 0.707), vec2(-0.707, 0.707)) * FRAGCOORD.xy / dot_size;
	float r = sqrt(s) * 0.62;
	float dots = 1.0 - smoothstep(r - 0.06, r + 0.06, length(fract(q) - 0.5));
	col = mix(col, col * 0.4, dots * step(0.01, s));

	// ink line around the outside and the holes
	if (n < gone + 0.04 || facing < 0.2) {
		col = smoke * 0.5;
	}

	ALBEDO = col;
}
