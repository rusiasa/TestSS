// Pioner Shaders 1.16 - Утилиты освещения
// Для Minecraft 1.16.5 Forge OptiFine

#ifndef LIGHTING_UTILS_H
#define LIGHTING_UTILS_H

const float PI = 3.14159265359;
const float EPSILON = 0.0001;

// === GGX Distribution ===
float ggxDistribution(float roughness, float NdotH) {
    float a = roughness * roughness;
    float a2 = a * a;
    float NdotH2 = NdotH * NdotH;
    float denom = NdotH2 * (a2 - 1.0) + 1.0;
    return a2 / (PI * denom * denom);
}

// === Smith GGX ===
float smithGGX(float roughness, float NdotV, float NdotL) {
    float a = roughness * roughness;
    float a2 = a * a;
    
    float visV = NdotV + sqrt(NdotV * (NdotV - NdotV * a2) + a2);
    float visL = NdotL + sqrt(NdotL * (NdotL - NdotL * a2) + a2);
    
    return 1.0 / (visV * visL);
}

// === Fresnel-Schlick ===
vec3 fresnelSchlick(float cosTheta, vec3 F0) {
    return F0 + (1.0 - F0) * pow(clamp(1.0 - cosTheta, 0.0, 1.0), 5.0);
}

// === Lambert Diffuse ===
float lambertDiffuse(float NdotL) {
    return max(NdotL, 0.0) / PI;
}

// === PBR освещение ===
vec3 pbrLighting(
    vec3 albedo, float metallic, float roughness,
    vec3 normal, vec3 viewDir, vec3 lightDir, vec3 lightColor,
    float shadowFactor
) {
    vec3 halfVec = normalize(viewDir + lightDir);
    
    float NdotL = max(dot(normal, lightDir), 0.0);
    float NdotV = max(dot(normal, viewDir), 0.0);
    float NdotH = max(dot(normal, halfVec), 0.0);
    float VdotH = max(dot(viewDir, halfVec), 0.0);
    
    vec3 F0 = mix(vec3(0.04), albedo, metallic);
    
    vec3 diffuse = (1.0 - metallic) * albedo / PI;
    
    float D = ggxDistribution(roughness, NdotH);
    float G = smithGGX(roughness, NdotV, NdotL);
    vec3 F = fresnelSchlick(VdotH, F0);
    
    vec3 specular = D * G * F / (4.0 * max(NdotV * NdotL, EPSILON));
    
    return (diffuse + specular) * lightColor * NdotL * shadowFactor;
}

// === Солнечное освещение ===
vec3 sunLighting(
    vec3 albedo, vec3 normal, vec3 viewDir,
    vec3 sunDir, vec3 sunColor, float sunAngle,
    float shadowFactor
) {
    float NdotL = max(dot(normal, sunDir), 0.0);
    float NdotV = max(dot(normal, viewDir), 0.0);
    
    vec3 halfVec = normalize(viewDir + sunDir);
    float NdotH = max(dot(normal, halfVec), 0.0);
    float VdotH = max(dot(viewDir, halfVec), 0.0);
    
    vec3 F0 = vec3(0.04);
    float D = ggxDistribution(0.4, NdotH);
    float G = smithGGX(0.4, NdotV, NdotL);
    vec3 F = fresnelSchlick(VdotH, F0);
    
    vec3 diffuse = albedo / PI;
    vec3 specular = D * G * F / (4.0 * max(NdotV * NdotL, EPSILON));
    
    float atmosphereFactor = clamp(sunAngle * 4.0, 0.0, 1.0);
    vec3 finalColor = (diffuse + specular) * sunColor * NdotL * shadowFactor;
    finalColor *= atmosphereFactor;
    
    return finalColor;
}

// === Окружающее освещение ===
vec3 ambientLighting(vec3 albedo, float ao, float sunAngle) {
    float dayFactor = clamp(sunAngle * 2.0 + 0.5, 0.0, 1.0);
    vec3 ambientColor = mix(vec3(0.02, 0.02, 0.08), vec3(0.3, 0.4, 0.6), dayFactor);
    return albedo * ambientColor * ao;
}

// === Расчёт неба ===
vec3 calculateSkyColor(vec3 viewDir, vec3 sunDir, float sunAngle) {
    float dayFactor = clamp(sunAngle * 2.0 + 0.5, 0.0, 1.0);
    float sunsetFactor = 1.0 - abs(sunAngle - 0.25) * 4.0;
    sunsetFactor = clamp(sunsetFactor * 2.0, 0.0, 1.0);
    
    float rayleigh = 1.0 / (1.0 + max(dot(viewDir, vec3(0.0, 1.0, 0.0)), 0.0) * 10.0);
    vec3 rayleighColor = vec3(0.3, 0.6, 1.0) * rayleigh;
    
    float mie = pow(max(dot(viewDir, sunDir), 0.0), 20.0);
    vec3 mieColor = vec3(1.0, 0.8, 0.4) * mie * 2.0;
    
    vec3 sunsetColor = vec3(1.0, 0.4, 0.1) * rayleigh * sunsetFactor;
    vec3 nightColor = vec3(0.02, 0.02, 0.08) * (1.0 - dayFactor);
    
    vec3 skyColor = rayleighColor * dayFactor + mieColor + sunsetColor + nightColor;
    return max(skyColor, vec3(0.0));
}

#endif