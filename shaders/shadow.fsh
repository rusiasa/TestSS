// Pioner Shaders 1.16 - Shadow Fragment Shader
// Для Minecraft 1.16.5 Forge OptiFine

#version 120

void main() {
    gl_FragData[0] = vec4(gl_FragCoord.z, 0.0, 0.0, 1.0);
}