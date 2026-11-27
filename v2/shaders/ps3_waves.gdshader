shader_type canvas_item;

uniform vec4 bg_color : source_color = vec4(0.831, 0.945, 0.976, 1.0);
uniform vec4 wave1_color : source_color = vec4(1.0, 1.0, 1.0, 0.65);
uniform vec4 wave2_color : source_color = vec4(0.50, 0.86, 0.96, 0.60);
uniform vec4 wave3_color : source_color = vec4(0.68, 0.92, 1.0, 0.50);
uniform float speed : hint_range(0.0, 2.0) = 0.40;
uniform bool is_active = true;
uniform float custom_time = 0.0;

void fragment() {
    vec2 uv = UV;
    float t = is_active ? (TIME * speed) : custom_time;

    // Fundo base uniforme
    vec4 col = bg_color;

    // Onda 1: Fita luminosa superior com crista nítida
    float wave1_y = 0.42 + sin(uv.x * 3.8 + t * 0.9) * 0.09 + cos(uv.x * 2.2 - t * 0.5) * 0.04;
    float dist1 = abs(uv.y - wave1_y);
    float glow1 = smoothstep(0.14, 0.0, dist1);
    float core1 = smoothstep(0.025, 0.0, dist1) * 0.6;
    float alpha1 = (glow1 * 0.55 + core1) * wave1_color.a;
    col = mix(col, vec4(wave1_color.rgb, 1.0), clamp(alpha1, 0.0, 1.0));

    // Onda 2: Fita central encorpada e sedosa estilo PS3 clássico
    float wave2_y = 0.56 + sin(uv.x * 3.4 - t * 1.1 + 1.2) * 0.11 + cos(uv.x * 4.6 + t * 0.6) * 0.05;
    float dist2 = abs(uv.y - wave2_y);
    float glow2 = smoothstep(0.18, 0.0, dist2);
    float core2 = smoothstep(0.035, 0.0, dist2) * 0.5;
    float alpha2 = (glow2 * 0.65 + core2) * wave2_color.a;
    col = mix(col, vec4(wave2_color.rgb, 1.0), clamp(alpha2, 0.0, 1.0));

    // Onda 3: Fita inferior fluida com degradê aqua
    float wave3_y = 0.72 + sin(uv.x * 2.6 + t * 0.8 + 2.4) * 0.08 + cos(uv.x * 3.8 - t * 0.4) * 0.04;
    float dist3 = abs(uv.y - wave3_y);
    float glow3 = smoothstep(0.15, 0.0, dist3);
    float core3 = smoothstep(0.03, 0.0, dist3) * 0.4;
    float alpha3 = (glow3 * 0.60 + core3) * wave3_color.a;
    col = mix(col, vec4(wave3_color.rgb, 1.0), clamp(alpha3, 0.0, 1.0));

    COLOR = col;
}
