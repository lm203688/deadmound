shader_type canvas_item;
// Heat-haze distortion used during arena surges and deep Endless layers.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float intensity = 0.0;
uniform float t = 0.0;
uniform vec4 tint : source_color = vec4(1.0, 0.42, 0.16, 1.0);

void fragment() {
	vec2 uv = SCREEN_UV;
	float w1 = sin(uv.y * 74.0 + t * 5.2);
	float w2 = sin(uv.y * 33.0 - t * 3.4 + uv.x * 14.0);
	float w3 = sin((uv.x + uv.y) * 46.0 + t * 2.1);
	uv.x += (w1 * 0.6 + w2 * 0.4) * 0.0048 * intensity;
	uv.y += w3 * 0.0016 * intensity;
	vec3 col = texture(screen_tex, uv).rgb;
	float shimmer = 0.5 + 0.5 * sin(uv.y * 150.0 - t * 9.0 + uv.x * 24.0);
	col += tint.rgb * intensity * (0.016 + 0.028 * shimmer);
	COLOR = vec4(col, 1.0);
}
