// Pioner Shaders 1.16 - Water Vertex Shader
// Для Minecraft 1.16.5 Forge OptiFine

#version 120

varying vec2 texCoord;
varying vec2 lightCoord;
varying vec3 normal;
varying vec3 viewPos;
varying vec4 color;

uniform float frameTimeCounter;
uniform mat4 gbufferModelViewInverse;

void main() {
    texCoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    lightCoord = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;
    
    normal = normalize(gl_NormalMatrix * gl_Normal);
    vec4 viewPos4 = gl_ModelViewMatrix * gl_Vertex;
    viewPos = viewPos4.xyz;
    
    color = gl_Color;
    
    gl_Position = ftransform();
}