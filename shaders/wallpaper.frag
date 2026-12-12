#version 440
// Transiciones de wallpaper para nueva-era (version ligera).
// mode 0 = papel que se quema, 1 = haz de luz que consume, 2 = singularidad.
// El frame viejo se dibuja arriba y su alpha se deshace con la onda: el video
// nuevo ya esta reproduciendose debajo, asi aparece de a poco sin saltos.
// Sin bucles ni ruido fractal, para correr a resolucion completa sin perder
// nitidez en el frame saliente.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float uProgress;
    int uMode;
    vec2 uOrigin;
    vec2 uResolution;
    float uTime;
    vec4 uWarm;
    vec4 uChar;
    vec4 uCool;
    vec4 uFrost;
    vec4 uVoid;
    vec4 uRim;
};

layout(binding = 1) uniform sampler2D source;

void main() {
    vec2 uv = qt_TexCoord0;
    float prog = clamp(uProgress, 0.0, 1.0);
    float aspectX = uResolution.x / uResolution.y;
    vec2 p0 = vec2((uv.x - uOrigin.x) * aspectX, uv.y - uOrigin.y);
    float d = length(p0) / 1.65;

    vec2 warp = vec2(0.0);
    float consumed = 0.0;
    vec3 tint = vec3(0.0);
    float tintA = 0.0;
    vec3 glow = vec3(0.0);
    float glowA = 0.0;
    float alpha = 1.0;

    if (uMode == 0) {
        // Papel que se quema: solo el frente carbonizado y su brillo. Sin
        // chispas por celda: a resolucion completa se veian como bloques.
        float grain = sin(uv.x * 34.0 + uTime * 1.8)
                    * sin(uv.y * 29.0 - uTime * 1.1)
                    + 0.45 * sin((uv.x - uv.y) * 57.0 + uTime * 0.7);
        float field = d + grain * 0.028;
        float th = prog * 1.35 - 0.16;
        consumed = 1.0 - smoothstep(th - 0.02, th + 0.03, field);
        float rim = exp(-pow((field - th) / 0.035, 2.0));
        float charBand = smoothstep(th - 0.17, th - 0.03, field)
                       * (1.0 - smoothstep(th - 0.03, th + 0.01, field));
        warp = vec2(sin(uv.y * 60.0 + uTime * 7.0),
                    cos(uv.x * 52.0 + uTime * 6.0)) * rim * 0.005;
        tint = mix(uChar.rgb, vec3(0.12, 0.05, 0.02), 0.5);
        tintA = charBand * 0.8 + rim * 0.3;
        glow = uWarm.rgb * rim * 1.5;
        glowA = rim * 0.9;
        alpha = max(1.0 - consumed, rim * 0.9);
    } else if (uMode == 1) {
        // Haz de luz: disco plateado con rayos que barren y consumen el frame.
        float ang = atan(p0.y, p0.x);
        float rays = pow(0.5 + 0.5 * sin(ang * 16.0 + uTime * 1.2), 6.0);
        float streak = 0.5 + 0.5 * sin(uv.x * 40.0 - uv.y * 28.0
                                       + uTime * 3.0);
        float field = d + rays * 0.022 + streak * 0.012;
        float front = prog * 1.85 - 0.18;
        consumed = 1.0 - smoothstep(front - 0.04, front + 0.04, field);
        float rim = exp(-pow((field - front) / 0.05, 2.0));
        tint = mix(uCool.rgb, uFrost.rgb, rays);
        tintA = rim * 0.45;
        glow = uFrost.rgb * (rim * 1.7 + rays * rim * 1.1)
             + uCool.rgb * streak * rim * 0.5;
        glowA = clamp(rim + rays * rim * 0.6, 0.0, 1.0);
        alpha = max(1.0 - consumed, rim);
    } else {
        // Singularidad: giro, lente gravitacional, grietas y horizonte.
        float swirl = (1.0 - smoothstep(0.0, 1.1, d)) * prog * 4.0;
        float cs = cos(swirl);
        float sn = sin(swirl);
        vec2 p = mat2(cs, -sn, sn, cs) * p0;
        warp = (p0 - p) / vec2(aspectX, 1.0);

        float ang = atan(p.y, p.x);
        float wave = sin(uv.x * 26.0 + uTime * 2.0)
                   * sin(uv.y * 19.0 - uTime * 1.3);
        float cracks = smoothstep(0.92, 0.99, sin(ang * 9.0 + wave * 2.0))
                     * (1.0 - smoothstep(0.05, 1.2, d));
        float front = prog * 1.25 - 0.18;
        float eat = 1.0 - smoothstep(front - 0.05, front + 0.05,
                                     d + wave * 0.03);
        consumed = max(eat, cracks * smoothstep(0.15, 0.55, prog));
        float coreR = 0.16 + prog * 0.20;
        float core = 1.0 - smoothstep(0.0, coreR, d);
        float ring = exp(-pow((d - coreR) / 0.04, 2.0));
        tint = mix(uVoid.rgb, vec3(0.0), core);
        tintA = clamp(core * 0.85 + cracks * 0.45, 0.0, 1.0);
        glow = uRim.rgb * ring * 1.25 + uWarm.rgb * ring * 0.45;
        glowA = clamp(ring * 0.9, 0.0, 1.0);
        alpha = max(1.0 - consumed, ring * 0.9);
    }

    vec4 src = texture(source, clamp(uv + warp, vec2(0.0), vec2(1.0)));
    vec3 col = mix(src.rgb, tint, tintA) + glow;
    alpha = clamp(alpha * src.a + glowA * 0.5, 0.0, 1.0);
    fragColor = vec4(clamp(col, 0.0, 1.0) * alpha, alpha) * qt_Opacity;
}
