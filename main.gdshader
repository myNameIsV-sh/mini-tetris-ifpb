shader_type canvas_item;

uniform vec4 outline_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float outline_size : hint_range(0.0, 4.0, 1.0) = 1.0;
uniform float inner_glow : hint_range(0.0, 1.0) = 0.25;

void fragment() {
	vec4 texture_color = texture(TEXTURE, UV);
	vec2 pixel_size = TEXTURE_PIXEL_SIZE * outline_size;
	
	float alpha = texture_color.a;
	float outline = 0.0;
	
	outline += texture(TEXTURE, UV + vec2(pixel_size.x, 0.0)).a;
	outline += texture(TEXTURE, UV + vec2(-pixel_size.x, 0.0)).a;
	outline += texture(TEXTURE, UV + vec2(0.0, pixel_size.y)).a;
	outline += texture(TEXTURE, UV + vec2(0.0, -pixel_size.y)).a;
	
	vec4 final_color = texture_color;
	if (texture_color.a > 0.0) {
		float highlight = (1.0 - UV.y) * inner_glow;
		final_color.rgb += vec3(highlight);
	}
	
	if (alpha == 0.0 && outline > 0.0) {
		COLOR = outline_color;
	} else {
		COLOR = final_color * COLOR;
	}
}