#version 460 core
#include <flutter/runtime_effect.glsl>

// The mic's orb: moving glass (canvas 42a, the owner's choice, 1 Jan 2027).
precision highp float;

uniform vec2 uSize;
uniform float uTime;
uniform float uLevel;

out vec4 fragColor;

void main() {
  vec2 p = FlutterFragCoord().xy / uSize * 2.0 - 1.0;
  // The glass fills the middle; its light falls on the rest.
  const float reach = 1.7;
  p *= reach;
  float d = length(p);
  vec3 indigo = vec3(0.282, 0.408, 1.0);
  vec3 violet = vec3(0.588, 0.361, 1.0);
  vec3 ice = vec3(0.47, 0.92, 0.88);
  float edge = 2.4 * reach / uSize.x;
  float inside = 1.0 - smoothstep(1.0 - edge, 1.0, d);
  float halo = pow(clamp((reach - d) / (reach - 0.8), 0.0, 1.0), 2.0) * (0.26 + uLevel * 0.22);
  float rr = min(d * d, 1.0);
  float z = sqrt(1.0 - rr);
  float bend = 1.0 + 0.9 * (1.0 - z);
  vec2 q = p * 1.5 * bend;
  float f = q.x + 0.55 * sin(q.y * 2.1 + uTime * 0.9) + 0.25 * sin(q.x * 3.0 - uTime * 0.6);
  float h = q.y + 0.55 * sin(f * 1.9 - uTime * 0.7) + 0.3 * uLevel * sin(q.x * 5.0 + uTime * 3.0);
  float w1 = 0.5 + 0.5 * sin(h * 1.7 + f * 0.9 + uTime * 0.35);
  float w2 = 0.5 + 0.5 * sin(f * 1.5 - h * 1.1 - uTime * 0.3);
  float r1 = w1 * w1 * w1;
  float r2 = pow(w2, 7.0);
  float rim = pow(1.0 - z, 2.6);
  float side = 0.5 + 0.5 * sin(atan(p.y, p.x) * 2.0 + uTime * 0.6);
  float body = 0.2 + 0.35 * (0.5 + 0.5 * sin(f * 1.4 + h));
  float hollow = 0.25 + 0.75 * min(1.0, rr * 1.35);
  float a = (body * 0.4 + r1 * (0.62 + uLevel * 0.5)) * hollow + rim * 0.8 * side;
  float b = r1 * w2 * (0.7 + uLevel * 0.5) * hollow + rim * (1.0 - side);
  float c = r2 * (0.42 + uLevel * 0.5) * hollow + pow(1.0 - z, 7.0) * 0.9;
  // dot, not pow: a power of a negative number is undefined.
  vec2 high = (p + vec2(0.36, 0.62)) * vec2(5.1, 9.5);
  vec2 low = (p - vec2(0.5, 0.56)) * 7.75;
  float shine = exp(-dot(high, high)) * 0.85 + exp(-dot(low, low)) * 0.35;
  vec3 glass = clamp((indigo * a + violet * b + ice * c) * (0.72 + 0.28 * z) + shine + 0.02, 0.0, 1.0);
  // Premultiplied.
  float glow = halo * (1.0 - inside);
  fragColor = vec4(glass * inside + indigo * glow, inside + glow);
}
