#include "math.inc"
#include "character.inc"
#include "breeze.inc"
#include <zlib.h>
#include <cstdint>
#include <cstdlib>
#include <cstring>
using B = unsigned char;
const int X = 960, Y = 720, N = 180, bytes = X * Y * 4;
const float scale = 1.6;
struct Pixel {
  B b, g, r, a;
};
Pixel out[Y][X];
static void shade(int x, int y, V rgb, float alpha) {
  if (x < 0 || y < 0 || x >= X || y >= Y || alpha <= 0)
    return;
  auto &p = out[y][x];
  alpha = sat(alpha);
  auto val = [alpha](int before, float v) {
    return (B)min(255.f, .5f + before * (1 - alpha) + v * alpha);
  };
  p = {val(p.b, rgb.z), val(p.g, rgb.y), val(p.r, rgb.x), val(p.a, 255)};
}
const V sky = {75, 168, 249}, pearl = {194, 232, 255}, rim = {72, 129, 218};
void star(float x, float y, float r, float a, V color, bool cross = false) {
  int limit = ceil(r * 1.4);
  for (int j = -limit; j <= limit; j++)
    for (int i = -limit; i <= limit; i++) {
      float u = (i + int(x) - x) / r, v = (j + int(y) - y) / r, d = u * u + v * v;
      float q = sm(1, 0, d);
      if (cross)
        q = .22 * q + .78 * sm(1, 0, sqrtf(abs(u)) + .86 * sqrtf(abs(v)));
      shade(int(x) + i, int(y) + j, color, q * a);
    }
}
void stroke(float x, float y, float alpha, V color) {
  int i = floorf(x), j = floorf(y);
  float u = x - i, v = y - j;
  shade(i, j, color, alpha * (1 - u) * (1 - v));
  shade(i + 1, j, color, alpha * u * (1 - v));
  shade(i, j + 1, color, alpha * (1 - u) * v);
  shade(i + 1, j + 1, color, alpha * u * v);
}
void ring(float cx, float cy, float r, float ry, float tilt, float start, float sweep, float a, V c) {
  float ct = cosf(tilt), st = sinf(tilt);
  int n = ceilf(1.65 * r * sweep);
  for (int i = 0; i < n; i++) {
    float p = start + sweep * i / n, u = r * cosf(p), v = ry * sinf(p);
    stroke(cx + u * ct - v * st, cy + v * ct + u * st, a, c);
  }
}
static B source[1920 * 1080 * 3], art[sizeof source];
void draw(float t) {
  memset(out, 0, bytes);
  memcpy(art, source, sizeof art);
  rig::Pose pose(t);
  rig::arm(art, source, pose);
  rig::expression(art, source, t);
  rig::breeze(art, t);
  auto h = pose.hand();
  float phase = t * tau / 12.f, breath = 0;
  float sx = (h.x - 384) / scale, sy = (h.y - 60) / scale + 24 + breath - 40 + 14 * cosf(2 * phase);
  float ax = 602, ay = 306;
  for (int y = 0; y < Y; y++)
    for (int x = 0; x < X; x++) {
      float u = (x - ax) / 360, v = (y - ay) / 313;
      float b = sat(1 - u * u - v * v);
      if (b > 0)
        shade(x, y, sky, b * b * .30);
    }
  for (int k = 0; k < 3; k++) {
    float r = 263 + k * 11;
    ring(ax, ay, r, r, 0, 0, tau, .24, rim);
    for (int i = 0; i < 6; i++)
      ring(ax, ay, r, r, 0, phase * (k == 1 ? -1 : 1) + k * .43 + i * tau / 6, .20 + k * .08, .67,
           k == 1 ? pearl : sky);
  }
  for (int i = 0; i < 60; i++) {
    float a = phase + tau * i / 60;
    float u = cosf(a), v = sinf(a);
    for (int j = 0; j < (i % 5 ? 4 : 10); j++)
      stroke(ax + (288 + j) * u, ay + (288 + j) * v, .83, sky);
    if (i % 10 == 0)
      star(ax + 292 * u, ay + 292 * v, 11, .85, pearl, true);
  }
  for (int y = 0; y < Y; y++) {
    float yy = (y - 24 - breath) * scale;
    if (yy < 1 || yy > 1077)
      continue;
    float fade = sm(0, 60, yy) * sm(1076, 720, yy);
    for (int x = 0; x < X; x++) {
      float xx = x * scale + 384;
      if (xx > 1917)
        continue;
      V v = rig::tap(art, xx, yy);
      float darkness = 255 - min(v.x, min(v.y, v.z));
      float ink = sm(3, 19, darkness);
      if (xx > 612 && xx < 715 && yy < 531)
        ink = 0;
      float face = sm(1, .76, powf((xx - 1270) / 126, 2) + powf((yy - 340) / 141, 2));
      float body = sm(1.0, .72, powf((xx - 1450) / 260, 2) + powf((yy - 680) / 300, 2));
      float curls = sm(1, .72, powf((xx - 1500) / 260, 2) + powf((yy - 570) / 284, 2));
      float chest = sm(1, .68, powf((xx - 1360) / 315, 2) + powf((yy - 776) / 263, 2));
      float fringe = sm(1, .79, powf((xx - 1322) / 187, 2) + powf((yy - 303) / 170, 2));
      float cover = max(ink, max(max(face, body), max(fringe, max(curls, chest))) * .98f);
      if (cover > 0) {
        float band = hump(xx + .32 * yy, 980 + 1100 * (.5 + .5 * sin(phase)), 65);
        V col = mix(v, {231, 246, 255}, band * .085f * sm(40, 143, darkness));
        // Let pearl highlights transmit more of the chat, keep ink and eyes crisp.
        // Pale negative space around the braid and wing is translucent, too.
        float snow = sm(47, 4, darkness);
        float pure = sm(12, 3, darkness);
        float alpha = cover * (1 - .38f * snow - .29f * pure);
        float edge = sm(15, 88, darkness);
        float cold = sm(18, 64, darkness) * sm(200, 100, darkness);
        V inked = {max(0.f, 255 - (255 - col.x) * 1.42f - 13 * cold),
                   max(0.f, 255 - (255 - col.y) * 1.34f - 8 * cold),
                   max(0.f, 255 - (255 - col.z) * 1.19f)};
        col = mix(col, inked, .66f + .33f * edge);
        shade(x, y, col, fade * alpha);
      }
    }
  }
  star(sx, sy, 126, .64, sky);
  for (int k = 0; k < 3; k++) {
    float tilt = -.38f + .30f * sinf(phase + k * 2), a = phase * (k == 1 ? -2 : 1) + 2.09 * k;
    float r = 68 + k * 17, ry = 22 + 6 * k;
    ring(sx, sy, r, ry, tilt, 0, tau, .72f, k == 0 ? sky : rim);
    float u = r * cosf(a), v = ry * sinf(a);
    star(sx + u * cosf(tilt) - v * sinf(tilt), sy + v * cosf(tilt) + u * sinf(tilt), 5, .98, pearl);
  }
  star(sx, sy, 55 + 9 * cosf(3 * phase), .99, sky, true);
  star(sx, sy, 22, .98, pearl, true);
  star(sx, sy, 5, .95, {255, 255, 255});
  mt19937 rng(42);
  uniform_real_distribution<float> uni(0, 1);
  for (int i = 0; i < 115; i++) {
    float z = uni(rng), u = fmodf(uni(rng) + t / 12, 1),
          x = 37 + 905 * uni(rng) + 31 * sin(phase + 14 * z), y = 669 - 621 * u;
    float pulse = sm(0, .19, u) * sm(1, .79, u) * (.52 + .48 * sin(phase * 3 + 21 * z));
    star(x, y, i % 9 ? 2 + z * 2 : 12 + z * 8, pulse * .98, i % 4 ? sky : pearl, i % 9 == 0);
  }
  for (int y = 0; y < Y; y++)
    for (int x = 0; x < X; x++) {
      float a = sm(0, 124, x) * sm(Y, Y - 110, y) * sm(0, 82, y) * sm(X, X - 55, x);
      auto &p = out[y][x];
      p.b *= a;
      p.g *= a;
      p.r *= a;
      p.a *= a;
    }
}
int main() {
  if (fread(source, 1, sizeof source, stdin) != sizeof source)
    return 2;
  vector<B> last(bytes, 0), delta(bytes), comp(compressBound(bytes));
  FILE *f = fopen("Aurora.frames", "wb");
  if (!f)
    return 3;
  for (int n = 0; n < N; n++) {
    draw(n / 15.f);
    B *p = (B *)out;
    for (int i = 0; i < bytes; i++) {
      delta[i] = p[i] ^ last[i];
      last[i] = p[i];
    }
    uLongf len = comp.size();
    if (compress2(comp.data(), &len, delta.data(), bytes, 4) != Z_OK)
      return 4;
    uint32_t s = len;
    fwrite(&s, 4, 1, f);
    fwrite(comp.data(), 1, s, f);
    if (fwrite(p, 1, bytes, stdout) != bytes)
      return 5;
  }
  return fclose(f);
}
