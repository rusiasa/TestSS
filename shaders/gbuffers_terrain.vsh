// Pioner Shaders 1.16 - Terrain Vertex Shader
// Колыхание травы, листьев и растений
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

uniform float frameTimeCounter;
uniform vec3 cameraPosition;
uniform mat4 gbufferModelViewInverse;

#include "lib/noise_utils.glsl"

// === Функция колыхания травы ===
float getSwayStrength(int id) {
    if (id == 31 || id == 37 || id == 38 || id == 175) return 1.0;
    if (id == 6) return 0.3;
    if (id == 18) return 0.5;
    if (id == 59) return 0.8;
    if (id == 141 || id == 142) return 0.7;
    if (id == 103) return 0.6;
    return 0.0;
}

void main() {
    texCoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    lightCoord = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;
    
    normal = normalize(gl_NormalMatrix * gl_Normal);
    vec4 viewPos4 = gl_ModelViewMatrix * gl_Vertex;
    viewPos = viewPos4.xyz;
    
    vec4 worldPos4 = gbufferModelViewInverse * viewPos4;
    worldPos = worldPos4.xyz + cameraPosition;
    
    color = gl_Color;
    
    isGrass = 0.0;
    isLeaf = 0.0;
    isWater = 0.0;
    
    vec3 pos = gl_Vertex.xyz;
    float swayStrength = getSwayStrength(gl_VertexID);
    
    // Колыхание травы
    if (swayStrength > 0.0) {
        float time = frameTimeCounter * 0.5;
        float windStrength = 0.03 * swayStrength;
        
        vec2 windPos = worldPos.xz * 0.05 + vec2(time * 0.3, time * 0.2);
        float windNoise = perlinNoise(windPos);
        float windNoise2 = perlinNoise(windPos * 2.0 + vec2(50.0));
        float wind = (windNoise * 2.0 - 1.0) * 0.5 + (windNoise2 * 2.0 - 1.0) * 0.25;
        
        float heightFactor = pos.y * 2.0;
        heightFactor = clamp(heightFactor, 0.0, 1.0);
        
        float swayX = sin(time * 1.5 + worldPos.x * 0.5 + worldPos.z * 0.3) * wind * windStrength * heightFactor;
        float swayZ = cos(time * 1.2 + worldPos.z * 0.5 + worldPos.x * 0.3) * wind * windStrength * heightFactor * 0.7;
        
        pos.x += swayX;
        pos.z += swayZ;
    }
    
    gl_Position = ftransform();
}