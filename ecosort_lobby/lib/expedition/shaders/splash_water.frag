#version 460 core
#include <flutter/runtime_effect.glsl>

uniform vec2 uUvScale;
uniform vec2 uUvOffset;
uniform float uSeconds;
uniform float uQuality;
uniform sampler2D uScene;
uniform sampler2D uRegions;
out vec4 fragColor;

void main() {
  vec2 uv = FlutterFragCoord().xy * uUvScale + uUvOffset;
  vec3 region = texture(uRegions, uv).rgb;
  float water = region.r;
  float falls = region.g;
  float mist = region.b * uQuality;
  float strength = max(water, max(falls, mist));
  if (strength < .003) {
    fragColor = vec4(0);
    return;
  }

  vec2 p = uv * vec2(887., 1774.);
  float t = uSeconds;
  // Uneven, short swells follow the photographed reflections.
  float broad = sin(p.y * .105 + p.x * .027 - t * 2.3);
  float cross = sin(p.y * .173 - p.x * .059 + t * 1.6);
  float wake = sin(p.y * .074 + sin(p.x * .037 + t * .42) * 1.3 - t * 2.8);
  float depth = smoothstep(990., 1450., p.y);
  vec2 surfaceShift = vec2(broad + .66 * cross, .48 * wake + .23 * cross);
  surfaceShift *= (1.1 + depth * 1.25) * (.84 + uQuality * .5);

  // Streaks advance downhill while thin source columns retain their shape.
  float column = p.x + p.y * .21;
  float vein = sin(column * .47 + sin(column * .16) * 2.);
  float drop = sin(p.y * .137 - t * 12.5 + vein * 2.9);
  float foam = sin(p.y * .239 - t * 18. + sin(column * .29) * 3.);
  vec2 cascadeShift = vec2(.35 * vein * drop, 2.2 * drop + .9 * foam);
  vec2 displacement = (surfaceShift * water + cascadeShift * falls) / vec2(887., 1774.);
  vec3 moved = texture(uScene, uv + displacement).rgb;

  float sparkle = smoothstep(.36, .88, max(moved.g, moved.b));
  float porous = .5 + .5 * sin(p.x * .39 + sin(p.y * .21) * 1.8 + t * 1.25);
  float highlight = water * sparkle * (.032 * broad + .045 * wake * porous);
  float whiteflow = falls * (.055 * drop + .03 * foam);
  moved *= 1. + highlight + whiteflow;
  vec2 drift = vec2(sin(p.x * .075 + t * .7), sin(p.y * .076 - t * 1.3));
  float vapor = mist * (.5 + .5 * drift.x * drift.y) * .07;
  moved = mix(moved, vec3(.64, .79, .80), vapor);
  float alpha = clamp(strength * .92, 0., 1.);
  fragColor = vec4(clamp(moved, 0., 1.) * alpha, alpha);
}
