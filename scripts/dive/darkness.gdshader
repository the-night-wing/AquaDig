shader_type canvas_item;
// Grotto darkness: a dark wash with a soft headlight hole around the sub.

uniform vec2 rect_size = vec2(540.0, 960.0);
uniform vec2 light_pos = vec2(270.0, 480.0);
uniform float radius = 120.0;
uniform float strength = 0.0;
uniform float flash = 0.0;

void fragment() {
	vec2 p = UV * rect_size;
	float d = distance(p, light_pos);
	float a = smoothstep(radius * 0.35, radius, d) * strength * (1.0 - flash);
	COLOR = vec4(0.01, 0.02, 0.06, a);
}
