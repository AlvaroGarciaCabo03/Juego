shader_type canvas_item;

varying vec4 draw_tint;

void vertex() {
	draw_tint = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a < 0.5) {
		discard;
	}
	// Keep the opacity of drawn shadows, rings and other untextured feedback.
	COLOR = vec4(tex.rgb, 1.0) * draw_tint;
}
