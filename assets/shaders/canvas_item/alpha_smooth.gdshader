shader_type canvas_item;

uniform float edge0 = 0.05;
uniform float edge1 = 0.02;

void fragment() {
	COLOR.a = smoothstep(COLOR.a,-edge0,edge1);
}
