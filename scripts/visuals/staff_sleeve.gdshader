shader_type spatial;
render_mode unshaded;
// Fixed soft light for near-camera geometry. The world rig uses actual store light.
uniform vec4 cloth : source_color;

void fragment() {
	float key = dot(normalize(NORMAL), normalize(vec3(-0.32, 0.76, 0.58)));
	ALBEDO = cloth.rgb * (0.74 + 0.32 * key);
}
