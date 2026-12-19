
shader_type canvas_item;

uniform vec4 fill_color : source_color = vec4(1.0, 0.39, 0.54, 1.0);
uniform vec4 empty_color : source_color = vec4(1.0);
uniform float fill : hint_range(-0.5, 1.0) = 0.5;

uniform float label_height = 64.0;
uniform float wave_height = 3.0;
uniform float wave_size = 0.15;
uniform float wave_speed = 4.0;

uniform float bob_amount : hint_range(0.0, 0.5) = 0.0;
uniform float bob_speed = 2.0;

varying vec2 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	float level = fill + sin(TIME * bob_speed) * bob_amount;
	float line = label_height * (1.0 - level) + sin(local_pos.x * wave_size + TIME * wave_speed) * wave_height;
	float filled = step(line, local_pos.y);
	COLOR.rgb *= mix(empty_color.rgb, fill_color.rgb, filled);
}
