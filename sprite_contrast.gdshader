shader_type canvas_item;

uniform bool enabled = true;
uniform float contrast : hint_range(0.5, 2.5, 0.01) = 1.32;
uniform float brightness : hint_range(-0.5, 0.5, 0.01) = 0.02;
uniform float saturation : hint_range(0.0, 2.0, 0.01) = 1.05;

void fragment() {
	vec4 tex = COLOR;
	if (enabled) {
		vec3 c = (tex.rgb - vec3(0.5)) * contrast + vec3(0.5 + brightness);
		c = clamp(c, vec3(0.0), vec3(1.0));
		float luma = dot(c, vec3(0.299, 0.587, 0.114));
		c = mix(vec3(luma), c, saturation);
		tex.rgb = clamp(c, vec3(0.0), vec3(1.0));
	}
	COLOR = tex;
}
