// Pioner Shaders 1.16 - Terrain Fragment Shader
// Для Minecraft 1.16.5 Forge OptiFine

#version 120

varying vec2 texCoord;
varying vec2 lightCoord;
varying vec3 normal;
varying vec3 viewPos;
varying vec3 worldPos;
varying vec4 color;
varying float isGrass;
varying float isLeaf;
varying float isWater;

uniform sampler2D texture;
uniform vec3 sunPosition;
uniform vec3 cameraPosition;
uniform float sunAngle;
uniform float rainStrength;
uniform float frameTimeCounter;
uniform mat4 gbufferProjection;
uniform mat4 gbufferModelView;
uniform mat4 gbufferProjectionInverse;
uniform mat4 gbufferModelViewInverse;

// Shadow
uniform sampler2D shadow;
uniform mat4 shadowProjection;
uniform mat4 shadowModelView;

#include "lib/color_utils.glsl"
#include "lib/lighting_utils.glsl"

// === Получение позиции в теневой карте ===
vec3 getShadowPos(vec3 worldPos) {
    vec4 shadowPos = shadowProjection * shadowModelView * vec4(worldPos, 1.0);
    shadowPos.xyz /= shadowPos.w;
    shadowPos.xyz = shadowPos.xyz * 0.5 + 0.5;
    return shadowPos.xyz;
}

// === PCF фильтрация теней ===
float getShadow(vec3 worldPos, vec3 normal, vec3 lightDir) {
    vec3 shadowPos = getShadowPos(worldPos);
    
    if (shadowPos.x < 0.0 || shadowPos.x > 1.0 || shadowPos.y < 0.0 || shadowPos.y > 1.0 || shadowPos.z < 0.0 || shadowPos.z > 1.0) {
        return 1.0;
    }
    
    float bias = max(0.001 * (1.0 - dot(normal, lightDir)), 0.0005);
    float shadow = 0.0;
    int samples = 2;
    float texelSize = 1.0 / 2048.0;
    
    for (int x = -samples; x <= samples; x++) {
        for (int y = -samples; y <= samples; y++) {
            vec2 offset = vec2(float(x), float(y)) * texelSize;
            float depth = texture2D(shadow, shadowPos.xy + offset).r;
            if (depth < shadowPos.z - bias) {
                shadow += 0.0;
            } else {
                shadow += 1.0;
            }
        }
    }
    
    float totalSamples = float((samples * 2 + 1) * (samples * 2 + 1));
    shadow /= totalSamples;
    
    return shadow;
}

void main() {
    vec4 albedo = texture2D(texture, texCoord) * color;
    
    if (albedo.a < 0.1) discard;
    
    vec3 fragNormal = normalize(normal);
    vec3 viewDir = normalize(-viewPos);
    
    vec3 sunDir = normalize(sunPosition);
    float sunFactor = clamp(sunAngle * 2.0 + 0.5, 0.0, 1.0);
    
    float shadowFactor = getShadow(worldPos, fragNormal, sunDir);
    
    vec3 sunLight = sunLighting(albedo.rgb, fragNormal, viewDir, sunDir, getSunColor(sunAngle), sunAngle, shadowFactor);
    
    float ao = 1.0;
    vec3 ambient = ambientLighting(albedo.rgb, ao, sunAngle);
    
    vec3 finalColor = sunLight + ambient;
    
    finalColor = acesFilmicToneMap(finalColor);
    finalColor = applyContrast(finalColor, 1.0);
    finalColor = applySaturation(finalColor, 1.0);
    finalColor = applyBrightness(finalColor, 1.0);
    finalColor = linearToSrgb(finalColor);
    
    gl_FragData[0] = vec4(finalColor, 1.0);
}