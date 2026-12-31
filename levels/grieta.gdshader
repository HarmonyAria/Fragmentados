// La herida del sol: crece según "progreso", la sangre fluye dentro y el óxido arde en el borde.
shader_type canvas_item;
render_mode unshaded;

uniform float progreso = 0.0;
uniform float opacidad = 1.0;

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(0.0, 1.0, 57.0, 58.0) + dot(i, vec2(1.0, 57.0))) * 43758.5453);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void fragment() {
	vec2 p = UV - 0.5;
	float r = length(p);
	float disco = smoothstep(0.485, 0.44, r); // nunca sale del sol
	vec4 d = texture(TEXTURE, UV);
	float edad = progreso - d.g;
	float visible_ = smoothstep(0.0, 0.03, edad);
	float tajo = d.r * visible_;
	float oxido = d.b * visible_;
	float flujo = ruido(UV * 14.0 + vec2(TIME * 0.6, -TIME * 1.7));
	float latido = 0.75 + 0.25 * sin(TIME * 4.0 - r * 26.0);
	vec3 herrumbre = mix(vec3(0.27, 0.09, 0.04), vec3(0.82, 0.4, 0.12), ruido(UV * 60.0));
	vec3 sangre = mix(vec3(0.05, 0.0, 0.02), vec3(0.62, 0.02, 0.06), smoothstep(0.45, 0.8, flujo) * latido);
	vec3 color = mix(herrumbre, sangre, smoothstep(0.35, 0.75, tajo));
	// el frente que avanza va al rojo vivo
	color += vec3(1.0, 0.55, 0.2) * tajo * smoothstep(0.12, 0.0, edad);
	float a = max(tajo, oxido);
	// el sol entero se enrojece a medida que se rompe
	float tinte = 0.42 * progreso * latido * (1.0 - a);
	color = mix(color, vec3(0.6, 0.04, 0.05), step(a, 0.01));
	COLOR = vec4(color, max(a, tinte) * disco * opacidad);
}
