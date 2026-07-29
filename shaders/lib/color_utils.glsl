// Pioner Shaders 1.16 - Утилиты цветокоррекции
// Для Minecraft 1.16.5 Forge OptiFine

#ifndef COLOR_UTILS_H
#define COLOR_UTILS_H

// === Цветовые константы ===
const vec3 SUN_COLOR = vec3(1.0, 0.8, 0.4);
const vec3 SUNSET_COLOR = vec3(1.0, 0.4, 0.1);
const vec3 NIGHT_COLOR = vec3(0.05, 0.05, 0.15);
const vec3 TORCH_COLOR = vec3(1.0, 0.6, 0.2);

// === Преобразование sRGB в линейное пространство ===
vec3 srgbToLinear(vec3 color) {
    return pow(color, vec3(2.2));
}

// === Преобразование линейного в sRGB ===
vec3 linearToSrgb(vec3 color) {
    return pow(color, vec3(1.0 / 2.2));
}

// === ACES Filmic тональный маппинг ===
vec3 acesFilmicToneMap(vec3 color) {
    float a = 2.51;
    float b = 0.03;
    float c = 2.43;
    float d = 0.59;
    float e = 0.14;
    return clamp((color * (a * color + b)) / (color * (c * color + d) + e), 0.0, 1.0);
}

// === Коррекция контраста ===
vec3 applyContrast(vec3 color, float contrast) {
    return (color - 0.5) * contrast + 0.5;
}

// === Коррекция насыщенности ===
vec3 applySaturation(vec3 color, float saturation) {
    float luminance = dot(color, vec3(0.299, 0.587, 0.114));
    return mix(vec3(luminance), color, saturation);
}

// === Коррекция яркости ===
vec3 applyBrightness(vec3 color, float brightness) {
    return color * brightness;
}

// === Виньетка ===
float vignette(vec2 uv, float strength) {
    vec2 center = uv - 0.5;
    float dist = length(center);
    return 1.0 - dist * dist * strength;
}

// === Функция для расчёта цвета неба ===
vec3 getSkyColor(float sunAngle, float horizonOffset) {
    float dayFactor = clamp(sunAngle * 2.0 + 0.5, 0.0, 1.0);
    float sunsetFactor = 1.0 - abs(sunAngle - 0.25) * 4.0;
    sunsetFactor = clamp(sunsetFactor * 2.0, 0.0, 1.0);
    
    vec3 daySky = vec3(0.3, 0.6, 1.0);
    vec3 sunsetSky = vec3(1.0, 0.4, 0.2);
    vec3 nightSky = vec3(0.02, 0.02, 0.08);
    
    vec3 skyColor = mix(nightSky, daySky, dayFactor);
    skyColor = mix(skyColor, sunsetSky, sunsetFactor * (1.0 - dayFactor));
    skyColor = mix(skyColor * 0.6, skyColor, 1.0 - horizonOffset);
    
    return skyColor;
}

// === Функция для расчёта цвета солнца ===
vec3 getSunColor(float sunAngle) {
    float sunsetFactor = 1.0 - abs(sunAngle - 0.25) * 4.0;
    sunsetFactor = clamp(sunsetFactor * 2.0, 0.0, 1.0);
    
    vec3 daySun = vec3(1.0, 0.85, 0.5);
    vec3 sunsetSun = vec3(1.0, 0.3, 0.05);
    
    return mix(daySun, sunsetSun, sunsetFactor);
}

// === Функция затухания света ===
float lightAttenuation(float distance, float range) {
    float distSq = distance * distance;
    float rangeSq = range * range;
    float attenuation = 1.0 / (distSq + 1.0);
    attenuation = (attenuation - 1.0 / (rangeSq + 1.0)) / (1.0 - 1.0 / (rangeSq + 1.0));
    return max(attenuation, 0.0);
}

#endif