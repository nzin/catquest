shader_type canvas_item;
// Turns a picture into gold: its dark lines stay dark, the rest goes from bronze
// to a pale shine with how light it was.

void fragment() {
	float light = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114));
	vec3 gold = mix(vec3(0.16, 0.08, 0.02), vec3(0.62, 0.40, 0.08), smoothstep(0.08, 0.36, light));
	gold = mix(gold, vec3(0.93, 0.70, 0.18), smoothstep(0.36, 0.56, light));
	gold = mix(gold, vec3(1.0, 0.93, 0.60), smoothstep(0.58, 0.78, light));
	COLOR.rgb = gold;
}
