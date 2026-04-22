shader_type canvas_item;

uniform float speed : hint_range(0.0, 1.0) = 0.01;
uniform float scale : hint_range(0.1, 10.0) = 1.0;
uniform float distortion : hint_range(0.0, 5.0) = 5.0;
uniform float lines : hint_range(1.0, 30.0) = 2.0;
uniform float contrast : hint_range(0.1, 5.0) = 3.0;

uniform float tilt : hint_range(-180.0, 180.0) = 0.0;
uniform bool auto_rotate = true;
uniform float rotation_speed : hint_range(-3.0, 3.0) = 0.01;

uniform vec2 effect_scale = vec2(1.0, 1.0);
uniform vec2 effect_offset = vec2(0.0, 0.0);
uniform float opacity : hint_range(0.0, 1.0) = 1.0;

uniform vec4 color_dark : source_color = vec4(0.03, 0.03, 0.03, 1.0);
uniform vec4 color_mid  : source_color = vec4(0.18, 0.18, 0.18, 1.0);
uniform vec4 color_light: source_color = vec4(0.38, 0.38, 0.38, 1.0);

float hash(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);

    float a = hash(i);
    float b = hash(i + vec2(1.0, 0.0));
    float c = hash(i + vec2(0.0, 1.0));
    float d = hash(i + vec2(1.0, 1.0));

    vec2 u = f * f * (3.0 - 2.0 * f);

    return mix(a, b, u.x)
        + (c - a) * u.y * (1.0 - u.x)
        + (d - b) * u.x * u.y;
}

float fbm(vec2 p) {
    float v = 0.0;
    float a = 0.5;
    for (int i = 0; i < 5; i++) {
        v += noise(p) * a;
        p *= 2.0;
        a *= 0.5;
    }
    return v;
}

vec2 rotate_vec2(vec2 p, float angle) {
    float s = sin(angle);
    float c = cos(angle);
    return vec2(
        p.x * c - p.y * s,
        p.x * s + p.y * c
    );
}

void fragment() {
    vec2 uv = SCREEN_UV;

    vec2 p = uv * 2.0 - 1.0;
    p.x *= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;

    p *= effect_scale;
    p += effect_offset;

    float rotation_angle = radians(tilt);
    if (auto_rotate) {
        rotation_angle += TIME * rotation_speed;
    }

    p = rotate_vec2(p, rotation_angle);

    float t = TIME * speed;

    vec2 q = vec2(
        fbm(p * scale + vec2(t, 0.0)),
        fbm(p * scale + vec2(0.0, t))
    );

    vec2 r = vec2(
        fbm((p + q * distortion) * scale + vec2(1.7, 9.2) + vec2(t, t)),
        fbm((p + q * distortion) * scale + vec2(8.3, 2.8) - vec2(t, t))
    );

    float f = fbm((p + r * distortion) * scale);

    float marble = sin((p.x + p.y + f * distortion) * lines);
    marble = marble * 0.5 + 0.5;
    marble = pow(marble, contrast);

    vec3 col = mix(color_dark.rgb, color_mid.rgb, smoothstep(0.2, 0.6, marble));
    col = mix(col, color_light.rgb, smoothstep(0.65, 1.0, marble));

    float mask = texture(TEXTURE, UV).a;
    mask = smoothstep(0.01, 0.99, mask);

    COLOR = vec4(col, mask * opacity);
}