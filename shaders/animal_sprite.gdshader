shader_type canvas_item;
// A pixel-art animal is greyed while it is still healing, the way the
// code-drawn animals are. Its coat is its own picture, not a colour shift.

uniform float healing = 1.0;

void fragment() {
	float grey = dot(COLOR.rgb, vec3(0.2126, 0.7152, 0.0722));
	COLOR.rgb = mix(vec3(grey), COLOR.rgb, mix(0.12, 1.0, healing));
}
