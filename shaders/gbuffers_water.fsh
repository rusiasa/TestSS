// Pioner Shaders 1.16 - Water Fragment Shader (ванильная вода)
// Для Minecraft 1.16.5 Forge OptiFine

#version 120

varying vec2 texCoord;
varying vec2 lightCoord;
varying vec3 normal;
varying vec3 viewPos;
varying vec4 color;

uniform sampler2D texture;
uniform vec3 sunPosition;
uniform float sunAngle;
uniform float frameTimeCounter;

#include "lib/color_utils.glsl"

void main() {
    vec4 albedo = texture2D(texture, texCoord) * color;
    
    if (albedo.a < 0.1) discard;
    
    vec3 fragNormal = normalize(normal);
    vec3 viewDir = normalize(-viewPos);
    vec3 sunDir = normalize(sunPosition);
    
    float NdotL = max(dot(fragNormal, sunDir), 0.0);
    vec3 sunColor = getSunColor(sunAngle) * NdotL;
    
    float dayFactor = clamp(sunAngle * 2.0 + 0.5, 0.0, 1.0);
    vec3 ambientColor = mix(vec3(0.02, 0.02, 0.08), vec3(0.3, 0.4, 0.6), dayFactor);
    
    // Ванильная вода - минимальная обработка
    vec3 finalColor = albedo.rgb * (sunColor + ambientColor);
    
    finalColor = acesFilmicToneMap(finalColor);
    finalColor = linearToSrgb(finalColor);
    
    gl_FragData[0] = vec4(finalColor, albedo.a);
}