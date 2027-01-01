#version 460 core
#include <flutter/runtime_effect.glsl>

// The listening screen: curtains of light that rise with the voice from one
// bright line (canvas 42b, the owner's choice, 1 Jan 2027). It is added on
// black.
precision highp float;

uniform vec2 uSize;
uniform float uTime;
uniform float uLevel;
// The height of the line, in logical pixels from the top.
uniform float uLine;
// 0 to 1: how far the line has opened from the middle.
uniform float uOpen;
// The light's colour: a cool blue, then the entry's own.
uniform vec3 uTint;

out vec4 fragColor;

void main() {
  vec2 p = FlutterFragCoord().xy;
  float u = (p.x - uSize.x * 0.5) / (uSize.x * 0.5) / max(mix(0.16, 1.0, uOpen), 0.01);
  if (abs(u) > 1.0) {
    fragColor = vec4(0.0);
    return;
  }
  vec3 deep = uTint * 0.5;
  vec3 hot = mix(uTint, vec3(1.0), 0.8);
  float hem = uLine + sin(u * 3.1 + uTime * 0.9) * 7.0 + sin(u * 5.3 - uTime * 1.2) * 4.0 * (1.0 + uLevel * 2.0);
  float up = hem - p.y;
  vec3 light = vec3(0.0);

  // The glow around the line.
  float far = length(vec2(u * 0.75, up / (96.0 + uLevel * 110.0)));
  light += mix(uTint * (0.5 + uLevel * 0.3), deep * 0.5, smoothstep(0.0, 0.4, far)) * pow(max(1.0 - far, 0.0), 1.4);

  // Two curtains, each in thin strips.
  for (int k = 0; k < 2; k++) {
    float n = float(k);
    float strip = floor(u * 90.0) / 90.0;
    float env = exp(-strip * strip * mix(2.6, 1.7, n));
    float fold = 0.5 + 0.5 * sin(strip * (5.0 + n * 4.0) + uTime * (0.9 - n * 1.7) + 1.4 * sin(strip * 3.0 - uTime * 0.6));
    float fine = 0.72 + 0.28 * sin(strip * 47.0 + uTime * 2.2 + n * 2.0) * sin(strip * 19.0 - uTime * 1.3);
    float tall = (34.0 + uLevel * 330.0) * env * (0.3 + 0.7 * fold) * fine * mix(1.0, 0.72, n);
    float at = up / max(tall, 1.0);
    if (up >= 0.0 && at < 1.0) {
      vec3 foot = mix(mix(uTint, deep, n), hot, env * 0.45 * fold) * (0.62 * env + 0.05);
      light += at < 0.3 ? mix(foot, uTint * 0.3 * env, at / 0.3) : uTint * 0.3 * env * (1.0 - (at - 0.3) / 0.7);
    }
    // And its reflection.
    if (up < 0.0) light += uTint * 0.2 * env * max(1.0 + up / 74.0, 0.0);
  }

  // The line itself, brightest in the middle.
  float middle = 1.0 - smoothstep(0.0, 1.0, abs(u));
  float thin = abs(up);
  light += mix(uTint, hot, middle) * sqrt(middle) * (exp(-thin * thin / 1.6) + exp(-thin / 5.0) * 0.35);

  light = clamp(light, 0.0, 1.0) * smoothstep(0.0, 0.6, uOpen);
  fragColor = vec4(light, max(light.r, max(light.g, light.b)));
}
