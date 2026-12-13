shader_type canvas_item;

// Textura do corpo: mid-brightness (claro) ou dark-mid-brightness (escuro),
// trocada em tempo de execução conforme o nível (ciclo de 10 do NES).
uniform sampler2D body_tex : source_color, filter_nearest;

const vec3 LUM = vec3(0.299, 0.587, 0.114);

void fragment() {
	// TEXTURE = full-brightness (face clara + corpo do atlas).
	vec4 face = texture(TEXTURE, UV);
	vec4 corpo = texture(body_tex, UV);

	float lum_face = dot(face.rgb, LUM);
	float lum_corpo = dot(corpo.rgb, LUM);

	// Face (branco) -> cor cheia da peça; demais pixels -> cor da peça
	// sombreada pela luminância do sprite do corpo (borda preta -> 0).
	float brilho = lum_face > 0.85 ? 1.0 : lum_corpo;

	COLOR = vec4(COLOR.rgb * brilho, face.a * COLOR.a);
}
