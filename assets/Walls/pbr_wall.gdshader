shader_type canvas_item;

uniform vec3 ldir = vec3(1.0);

uniform sampler2D diff: source_color;
uniform sampler2D norm: source_color;

void fragment() {
	// Dirty
	float dif = dot(texture(norm, UV).rgb+1.0/2.0, normalize(ldir));
	vec4 col = texture(diff,UV);
	COLOR = vec4(col.rgb*dif,col.a);
}
