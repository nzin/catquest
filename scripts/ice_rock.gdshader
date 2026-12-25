shader_type canvas_item;
// Repaints the grey rock of the cave pack as ice: each grey becomes one of
// three blues, according to how light it is.

uniform vec3 dark : source_color;
uniform vec3 mid : source_color;
uniform vec3 light : source_color;

void fragment() {
	float grey = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114));
	vec3 low = mix(dark, mid, clamp((grey - 0.2) / 0.18, 0.0, 1.0));
	COLOR.rgb = mix(low, light, clamp((grey - 0.39) / 0.13, 0.0, 1.0));
}
