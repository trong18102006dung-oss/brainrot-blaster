shader_type canvas_item;

uniform float hue_shift : hint_range(-1.0, 1.0) = 0.0;
uniform float sat_boost : hint_range(0.0, 2.0) = 1.0;
uniform float val_boost : hint_range(0.5, 1.8) = 1.0;
uniform vec3 tint_color : source_color = vec3(1.0, 1.0, 1.0);
uniform float tint_strength : hint_range(0.0, 1.0) = 0.0;
uniform float rainbow_speed : hint_range(0.0, 2.0) = 0.0;
uniform float sheen_strength : hint_range(0.0, 1.0) = 0.0;

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec3 hsv = rgb2hsv(tex.rgb);
	float dyn_hue = hue_shift + (rainbow_speed > 0.0 ? fract(TIME * rainbow_speed + UV.y * 0.85 + UV.x * 0.45) : 0.0);
	hsv.x = fract(hsv.x + dyn_hue);
	hsv.y = clamp(hsv.y * sat_boost, 0.0, 1.0);
	hsv.z = clamp(hsv.z * val_boost, 0.0, 1.28);
	vec3 col = hsv2rgb(hsv);
	float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 tinted = tint_color * clamp(lum * 1.45 + 0.12, 0.0, 1.35);
	col = mix(col, tinted, tint_strength);
	if (sheen_strength > 0.0) {
		float wave = smoothstep(0.55, 1.0, sin((UV.x + UV.y) * 5.5 - TIME * 3.4) * 0.5 + 0.5);
		col += tint_color * wave * sheen_strength * 0.32;
	}
	COLOR = vec4(col, tex.a) * COLOR;
}
