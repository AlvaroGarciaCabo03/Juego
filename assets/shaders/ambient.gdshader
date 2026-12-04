shader_type canvas_item;
render_mode unshaded;

uniform float clock = 0.0;
uniform int station = 0;
uniform bool motion_enabled = true;
varying vec2 canvas_position;

void vertex() {
	canvas_position = VERTEX;
}

float soft_box(vec2 p, vec2 center, vec2 radius) {
	vec2 edge = 1.0 - smoothstep(radius - vec2(8.0), radius, abs(p - center));
	return edge.x * edge.y;
}

void fragment() {
	vec2 p = canvas_position;
	vec2 sample_uv = UV;
	float t = clock;
	float active = float(motion_enabled);
	vec4 original = texture(TEXTURE, UV);
	// Only the pale steam moves; surrounding wood and stove retain their position.
	if (station == 1) {
		float smoke = soft_box(p, vec2(510.0, 248.0), vec2(92.0, 74.0));
		float neutral = 1.0 - smoothstep(0.10, 0.23, max(original.r, max(original.g, original.b)) - min(original.r, min(original.g, original.b)));
		float shift_x = floor(sin(p.y * 0.045 - t * 1.570796327) * 2.0);
		sample_uv.x += shift_x * TEXTURE_PIXEL_SIZE.x * smoke * neutral * active;
	}
	vec4 tex = texture(TEXTURE, sample_uv);
	// Warm lamps flicker locally: never flash or tint the whole screen.
	vec2 lamp = station == 2 ? vec2(50.0, 94.0) : vec2(65.0, 130.0);
	float lamp_mask = soft_box(p, lamp, vec2(33.0, 43.0));
	float flicker = sin(t * 2.879793266) * 0.035 + sin(t * 7.068583471 + 1.4) * 0.018;
	tex.rgb += vec3(1.0, 0.56, 0.17) * lamp_mask * flicker * active;
	if (station == 1) {
		float flame = soft_box(p, vec2(514.0, 421.0), vec2(89.0, 16.0));
		float blue = step(tex.r + 0.08, tex.b);
		tex.rgb += vec3(0.08, 0.24, 0.38) * flame * blue * sin(t * 5.235987756) * 0.18 * active;
	}
	if (station == 2) {
		float candle = soft_box(p, vec2(773.0, 175.0), vec2(15.0, 24.0));
		tex.rgb += vec3(1.0, 0.65, 0.23) * candle * flicker * 1.5 * active;
	}
	COLOR = tex;
}
