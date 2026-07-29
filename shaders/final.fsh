// Pioner Shaders 1.16 - Final Fragment Shader
// Финальный проход
// Для Minecraft 1.16.5 Forge OptiFine

#version 120

uniform sampler2D colortex0;

uniform float viewWidth;
uniform float viewHeight;

void main() {
    vec2 uv = gl_FragCoord.xy / vec2(viewWidth, viewHeight);
    vec4 color = texture2D(colortex0, uv);
    
    gl_FragData[0] = color;
}