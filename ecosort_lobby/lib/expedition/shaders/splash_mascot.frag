#version 460 core
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uBreath;
uniform float uHead;
uniform float uHand;
uniform float uBlink;
uniform float uQuality;
uniform sampler2D uMascot;
out vec4 fragColor;

const vec2 art = vec2(980., 1220.);

vec4 sampleArt(vec2 p) {
  return texture(uMascot, p / art);
}

vec4 eyelid(vec4 original, vec2 p, float centerX, float radius,
    float baseline, float upper, float lower, float tilt, float snout) {
  float closed = smoothstep(.82, .995, uBlink);
  float x = (p.x - centerX) / (radius + 3.5 * closed);
  if (abs(x) >= 1.) return original;
  float curve = sqrt(1. - x * x);
  float mid = baseline + tilt * x;
  float top = mid - (upper + 3. * closed) * curve;
  float bottom = mid + (lower + 6. * closed) * curve;
  float mask = smoothstep(top - 1., top + 2., p.y) *
      (1. - smoothstep(bottom - 2., bottom + 1., p.y));
  mask *= mix(1., smoothstep(695. + max(p.y - 295., 0.) * .16,
      701. + max(p.y - 295., 0.) * .16, p.x), snout);
  if (mask < .001) return original;
  float height = bottom - top;
  float upperEdge = top + height * .8 * uBlink;
  float lowerEdge = bottom - height * .2 * uBlink;
  float upperCover = 1. - smoothstep(upperEdge - 1.8, upperEdge + 1., p.y);
  float lowerCover = smoothstep(lowerEdge - 1., lowerEdge + 1.8, p.y) * uBlink;
  vec4 lid = sampleArt(vec2(p.x, top - 28. + (p.y - top) * .14));
  vec4 cheek = sampleArt(vec2(p.x - snout * 9., bottom + 10. + (bottom - p.y) * .12));
  lid = mix(lid, cheek, smoothstep(top, bottom, p.y) * .27);
  float crease = exp(-abs(upperEdge - p.y) * .65) * smoothstep(.09, .8, uBlink);
  vec4 closingLid = lid;
  closingLid.rgb *= 1. - crease * .53;
  vec4 result = mix(original, cheek, lowerCover * mask);
  result = mix(result, closingLid, upperCover * mask);
  // At full closure, the two lids meet at one crease with no bright sclera
  // showing through the blend between them.
  float seam = top + height * .8;
  vec4 shut = mix(lid, cheek, smoothstep(seam - 1.8, seam + 1.8, p.y));
  shut.rgb *= 1. - exp(-abs(seam - p.y) * .43) * .82 * curve;
  return mix(result, shut, mask * closed);
}

void main() {
  vec2 p = FlutterFragCoord().xy / uSize * art;
  float head = smoothstep(140., 325., p.x) * (1. - smoothstep(744., 830., p.x)) *
      (1. - smoothstep(395., 570., p.y));
  float torso = smoothstep(374., 545., p.y) * (1. - smoothstep(750., 990., p.y));
  float hand = smoothstep(726., 880., p.x) * smoothstep(285., 357., p.y) *
      (1. - smoothstep(534., 730., p.y));
  // Local offsets reach zero well above both planted feet.
  p -= vec2(uHead * 2.9, uHead * 1.9 + uBreath * 1.25) * head;
  p -= vec2((p.x - 537.) * .009, -3.2) * torso * uBreath;
  p -= vec2(uHand * 3.8, uHand * -3.3) * hand * (.82 + uQuality * .36);

  vec4 color = sampleArt(p);
  if (uBlink > .003 && p.y > 178. && p.y < 357.) {
    if (p.x < 585.) {
      color = eyelid(color, p, 502., 66., 254., 62., 49., -1., 0.);
    } else if (p.x > 686.) {
      color = eyelid(color, p, 726., 35., 289., 51., 57., 3., 1.);
    }
  }
  fragColor = color;
}
