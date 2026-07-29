// Pioner Shaders 1.16 - Утилиты шума
// Для Minecraft 1.16.5 Forge OptiFine

#ifndef NOISE_UTILS_H
#define NOISE_UTILS_H

// === Псевдослучайные функции ===

float hash(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

float hash(vec3 p) {
    p = fract(p * 0.3183099 + 0.1);
    p *= 17.0;
    return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

// === 2D Value Noise ===
float valueNoise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    
    float a = hash(i);
    float b = hash(i + vec2(1.0, 0.0));
    float c = hash(i + vec2(0.0, 1.0));
    float d = hash(i + vec2(1.0, 1.0));
    
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// === 2D Perlin Noise ===
float perlinNoise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    
    vec2 a = i;
    vec2 b = i + vec2(1.0, 0.0);
    vec2 c = i + vec2(0.0, 1.0);
    vec2 d = i + vec2(1.0, 1.0);
    
    vec2 gradA = normalize(vec2(hash(a), hash(a + 100.0)) * 2.0 - 1.0);
    vec2 gradB = normalize(vec2(hash(b), hash(b + 100.0)) * 2.0 - 1.0);
    vec2 gradC = normalize(vec2(hash(c), hash(c + 100.0)) * 2.0 - 1.0);
    vec2 gradD = normalize(vec2(hash(d), hash(d + 100.0)) * 2.0 - 1.0);
    
    float dotA = dot(gradA, f);
    float dotB = dot(gradB, f - vec2(1.0, 0.0));
    float dotC = dot(gradC, f - vec2(0.0, 1.0));
    float dotD = dot(gradD, f - vec2(1.0, 1.0));
    
    return mix(mix(dotA, dotB, f.x), mix(dotC, dotD, f.x), f.y) * 0.5 + 0.5;
}

// === FBM (Fractal Brownian Motion) ===
float fbm(vec2 p, int octaves) {
    float value = 0.0;
    float amplitude = 0.5;
    float frequency = 1.0;
    
    for (int i = 0; i < 8; i++) {
        if (i >= octaves) break;
        value += amplitude * valueNoise(p * frequency);
        frequency *= 2.0;
        amplitude *= 0.5;
    }
    
    return value;
}

// === Worley Noise ===
float worleyNoise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    
    float minDist = 1.0;
    
    for (int x = -1; x <= 1; x++) {
        for (int y = -1; y <= 1; y++) {
            vec2 neighbor = vec2(float(x), float(y));
            vec2 point = vec2(hash(i + neighbor), hash(i + neighbor + 100.0));
            vec2 diff = neighbor + point - f;
            float dist = length(diff);
            minDist = min(minDist, dist);
        }
    }
    
    return minDist;
}

// === Облачный шум ===
float cloudNoise(vec2 p, float time) {
    vec2 wind = vec2(time * 0.01, time * 0.005);
    vec2 q = p * 0.005 + wind;
    
    float f1 = fbm(q, 4);
    float f2 = fbm(q * 2.0 + vec2(100.0), 3);
    float f3 = worleyNoise(q * 3.0);
    
    return mix(f1, f2, 0.3) * 0.7 + f3 * 0.3;
}

#endif