// Pioner Shaders 1.16 - Composite Fragment Shader
// Пост-обработка: Bloom, облака, небо
// Для Minecraft 1.16.5 Forge OptiFine

#version 120

uniform sampler2D colortex0;
uniform sampler2D depthtex0;

uniform mat4 gbufferProjection;
uniform mat4 gbufferProjectionInverse;
uniform mat4 gbufferModelView;
uniform mat4 gbufferModelViewInverse;

uniform vec3 cameraPosition;
uniform vec3 sunPosition;
uniform vec3 moonPosition;
uniform float sunAngle;
uniform float rainStrength;
uniform float frameTimeCounter;
uniform float viewWidth;
uniform float viewHeight;
uniform float near;
uniform float far;
uniform int isEyeInWater;

#include "lib/color_utils.glsl"
#include "lib/noise_utils.glsl"

// === Восстановление позиции в мире из глубины ===
vec3 getWorldPos(vec2 uv, float depth) {
    vec4 clipPos = vec4(uv * 2.0 - 1.0, depth * 2.0 - 1.0, 1.0);
    vec4 viewPos = gbufferProjectionInverse * clipPos;
    viewPos /= viewPos.w;
    vec4 worldPos = gbufferModelViewInverse * viewPos;
    return worldPos.xyz + cameraPosition;
}

// === Восстановление позиции в пространстве вида ===
vec3 getViewPos(vec2 uv, float depth) {
    vec4 clipPos = vec4(uv * 2.0 - 1.0, depth * 2.0 - 1.0, 1.0);
    vec4 viewPos = gbufferProjectionInverse * clipPos;
    return viewPos.xyz / viewPos.w;
}

// === Рендеринг солнца ===
vec3 renderSun(vec3 viewDir, vec3 sunDir, float sunAngle) {
    float dayFactor = clamp(sunAngle * 2.0 + 0.5, 0.0, 1.0);
    float sunsetFactor = 1.0 - abs(sunAngle - 0.25) * 4.0;
    sunsetFactor = clamp(sunsetFactor * 2.0, 0.0, 1.0);
    
    float sunDot = dot(viewDir, sunDir);
    float sunSize = 0.05;
    
    float sunCore = pow(max(sunDot, 0.0), 1.0 / sunSize);
    vec3 sunColor = getSunColor(sunAngle);
    vec3 sunGlow = sunColor * sunCore * 2.0;
    
    float sunGlowRadius = pow(max(sunDot, 0.0), 5.0);
    vec3 glowColor = mix(sunColor, vec3(1.0, 0.5, 0.2), sunsetFactor);
    sunGlow += glowColor * sunGlowRadius * 0.5;
    
    float godRays = pow(max(sunDot, 0.0), 50.0);
    sunGlow += sunColor * godRays * 0.3;
    
    return sunGlow * dayFactor;
}

// === Рендеринг облаков ===
vec3 renderClouds(vec3 viewDir, float time, float sunAngle, vec3 sunDir) {
    float dayFactor = clamp(sunAngle * 2.0 + 0.5, 0.0, 1.0);
    
    float upFactor = max(viewDir.y, 0.0);
    if (upFactor < 0.01) return vec3(0.0);
    
    float cloudHeight = 128.0;
    
    vec3 rayDir = viewDir;
    
    float t = (cloudHeight - cameraPosition.y) / rayDir.y;
    if (t < 0.0) return vec3(0.0);
    
    vec3 cloudPos = cameraPosition + rayDir * t;
    
    vec2 cloudUV = cloudPos.xz * 0.001;
    vec2 wind = vec2(time * 0.005, time * 0.003);
    
    float cloudDensity = 0.0;
    float amplitude = 1.0;
    float frequency = 1.0;
    
    for (int i = 0; i < 5; i++) {
        vec2 samplePos = cloudUV * frequency + wind;
        float noise = valueNoise(samplePos);
        cloudDensity += noise * amplitude;
        frequency *= 2.0;
        amplitude *= 0.5;
    }
    
    cloudDensity = clamp((cloudDensity - 0.4) * 2.0, 0.0, 1.0);
    
    vec3 dayCloudColor = vec3(1.0, 1.0, 1.0);
    vec3 sunsetCloudColor = vec3(1.0, 0.6, 0.3);
    vec3 nightCloudColor = vec3(0.1, 0.1, 0.2);
    
    float sunsetFactor = 1.0 - abs(sunAngle - 0.25) * 4.0;
    sunsetFactor = clamp(sunsetFactor * 2.0, 0.0, 1.0);
    
    vec3 baseCloudColor = mix(nightCloudColor, dayCloudColor, dayFactor);
    baseCloudColor = mix(baseCloudColor, sunsetCloudColor, sunsetFactor * (1.0 - dayFactor));
    
    float sunLight = max(dot(normalize(vec3(0.0, 1.0, 0.0)), sunDir), 0.0);
    vec3 sunLightColor = getSunColor(sunAngle) * sunLight * 0.5;
    
    vec3 cloudColor = baseCloudColor + sunLightColor;
    float cloudAlpha = cloudDensity * 0.8;
    
    return cloudColor * cloudAlpha;
}

// === Bloom эффект ===
vec3 bloom(sampler2D tex, vec2 uv, vec2 texelSize) {
    vec3 color = texture2D(tex, uv).rgb;
    
    float luminance = dot(color, vec3(0.299, 0.587, 0.114));
    float brightMask = max(luminance - 0.8, 0.0) / max(luminance, 0.001);
    vec3 brightColor = color * brightMask;
    
    vec3 blurH = vec3(0.0);
    float totalWeight = 0.0;
    int radius = 5;
    
    for (int x = -radius; x <= radius; x++) {
        vec2 offset = vec2(float(x), 0.0) * texelSize;
        float weight = exp(-float(x * x) / (2.0 * 4.0));
        blurH += texture2D(tex, uv + offset).rgb * brightMask * weight;
        totalWeight += weight;
    }
    blurH /= totalWeight;
    
    vec3 blurV = vec3(0.0);
    totalWeight = 0.0;
    
    for (int y = -radius; y <= radius; y++) {
        vec2 offset = vec2(0.0, float(y)) * texelSize;
        float weight = exp(-float(y * y) / (2.0 * 4.0));
        blurV += texture2D(tex, uv + offset).rgb * brightMask * weight;
        totalWeight += weight;
    }
    blurV /= totalWeight;
    
    vec3 bloomColor = (blurH + blurV) * 0.5;
    return bloomColor * 0.3;
}

// === Виньетка ===
float vignette(vec2 uv) {
    vec2 center = uv - 0.5;
    float dist = length(center);
    return 1.0 - dist * dist * 0.5;
}

// === Атмосферная дымка ===
vec3 fog(vec3 color, vec3 viewPos, vec3 skyColor, float sunAngle) {
    float dayFactor = clamp(sunAngle * 2.0 + 0.5, 0.0, 1.0);
    float distance = length(viewPos);
    float fogFactor = 1.0 - exp(-distance * 0.002);
    
    vec3 fogColor = mix(vec3(0.05, 0.05, 0.1), vec3(0.6, 0.7, 0.9), dayFactor);
    
    return mix(color, fogColor, fogFactor);
}

void main() {
    vec2 uv = gl_FragCoord.xy / vec2(viewWidth, viewHeight);
    float depth = texture2D(depthtex0, uv).r;
    
    vec3 worldPos = getWorldPos(uv, depth);
    vec3 viewPos = getViewPos(uv, depth);
    vec3 viewDir = normalize(viewPos);
    
    vec3 sceneColor = texture2D(colortex0, uv).rgb;
    
    vec3 sunDir = normalize(sunPosition);
    vec3 moonDir = normalize(moonPosition);
    
    vec3 skyColor = calculateSkyColor(viewDir, sunDir, sunAngle);
    vec3 sunColor = renderSun(viewDir, sunDir, sunAngle);
    vec3 cloudColor = renderClouds(viewDir, frameTimeCounter, sunAngle, sunDir);
    
    vec3 finalSky = skyColor + sunColor + cloudColor;
    
    if (depth >= 1.0) {
        gl_FragData[0] = vec4(finalSky, 1.0);
        return;
    }
    
    vec3 finalColor = sceneColor;
    
    vec2 texelSize = vec2(1.0 / viewWidth, 1.0 / viewHeight);
    vec3 bloomColor = bloom(colortex0, uv, texelSize);
    finalColor += bloomColor;
    
    finalColor = fog(finalColor, viewPos, skyColor, sunAngle);
    finalColor *= vignette(uv);
    
    finalColor = linearToSrgb(finalColor);
    
    gl_FragData[0] = vec4(finalColor, 1.0);
}