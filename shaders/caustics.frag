#version 460 core
#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uSize;
uniform float uTime;

out vec4 fragColor;

// Cellular / Voronoi noise (ported from the reference GLSL).
vec2 voronoi(vec2 p) {
  vec2 g = floor(p);
  vec2 f = fract(p);
  vec2 res = vec2(8.0);
  for (int j = -1; j <= 1; j++) {
    for (int i = -1; i <= 1; i++) {
      vec2 b = vec2(float(i), float(j));
      vec2 r = b - f + fract(sin(dot(g + b, vec2(127.1, 311.7))) * 43758.5453);
      r += 0.3 * sin(uTime * 0.4 + 6.2831 *
            fract(sin(dot(g + b, vec2(57.1, 31.7))) * 43758.5453));
      float d = dot(r, r);
      if (d < res.x) { res.y = res.x; res.x = d; }
      else if (d < res.y) { res.y = d; }
    }
  }
  return res;
}

void main() {
  vec2 st = FlutterFragCoord().xy / uSize;
  vec2 uv = st * 6.0 + vec2(uTime * 0.04, uTime * 0.03);
  vec2 v = voronoi(uv);
  float c = smoothstep(0.0, 0.15, v.y - v.x);
  vec3 col = mix(vec3(0.0, 0.13, 0.17), vec3(0.0, 0.9, 1.0), c * 0.6);
  fragColor = vec4(col, c * 0.22);
}
