shader_type canvas_item;
// Frosted glass (2026-12-23): what is under the node, blurred and tinted. Behind a dialog it fills
// the window; behind a bar or a dock, corner > 0 cuts it to a rounded rect of rect_size.
// 13 taps over a mip level of the screen copy, so it stays cheap on the Compatibility renderer.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float amount : hint_range(0.0, 1.0) = 1.0;
uniform float radius = 9.0;
uniform vec4 tint : source_color = vec4(0.16, 0.07, 0.2, 0.38);
uniform float corner = 0.0;
uniform vec2 rect_size = vec2(1.0, 1.0);

void fragment() {
	float lod = 2.0 * amount;
	vec2 stp = SCREEN_PIXEL_SIZE * radius * amount;
	vec3 c = textureLod(screen_texture, SCREEN_UV, lod).rgb * 0.16;
	for (int i = 0; i < 12; i++) {
		float a = float(i) * 0.5235988; // 30 degrees
		float r = (i % 2 == 0) ? 1.0 : 2.0;
		c += textureLod(screen_texture, SCREEN_UV + vec2(cos(a), sin(a)) * stp * r, lod).rgb * 0.07;
	}
	float mask = 1.0;
	if (corner > 0.0) {
		vec2 q = abs((UV - 0.5) * rect_size) - rect_size * 0.5 + corner;
		float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - corner;
		mask = clamp(0.5 - d, 0.0, 1.0);
	}
	COLOR = vec4(mix(c, tint.rgb, tint.a), amount * mask);
}
