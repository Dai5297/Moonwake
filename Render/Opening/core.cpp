#include <cmath>
#include <algorithm>
#include <vector>
#include <random>
#include <cstdio>
using namespace std;
const double pi = M_PI, tau = 2 * M_PI, D = pi / 180.;
constexpr int W = 1920, H = 1200;
struct V {
  float x, y, z;
  V operator+(V a) const { return {x + a.x, y + a.y, z + a.z}; }
  V operator*(float a) const { return {x * a, y * a, z * a}; }
  V operator-(V a) const { return {x - a.x, y - a.y, z - a.z}; }
};
V cyan = {.84, .86, .88}, ice = {1.31, 1.32, 1.33}, blue = {.48, .50, .53}, aqua = {1.0, 1.0, 1.0},
  gold = {2.6, .92, .23}, white = {1.88, 1.88, 1.88}, accent = {.08, 1.15, 2.6};
V mix(V a, V b, float d) { return a + (b - a) * d; }
float sat(float a) { return min(1.f, max(0.f, a)); }
float sm(float a, float b, float x) {
  x = sat((x - a) / (b - a));
  return x * x * (3 - 2 * x);
}
float eout(float x) { return 1 - powf(1 - sat(x), 4); }
float hump(float t, float c, float s) { return expf(-powf((t - c) / s, 2)); }
V pol(float r, float t) { return {r * cosf(t), r * sinf(t), 0}; }
V rotate(V p, float a) {
  float u = cosf(a), v = sinf(a);
  return {p.x * u - p.y * v, p.x * v + p.y * u, p.z};
}
thread_local V *img;
thread_local V origin;
inline void dot(V p, V c) {
  float fx = p.x + origin.x, fy = p.y + origin.y;
  if (fx < 0 || fy < 0 || fx >= W - 1 || fy >= H - 1)
    return;
  int x = fx, y = fy;
  V *b = img + x + y * W;
  fx -= x;
  fy -= y;
  b[0] = b[0] + c * ((1 - fx) * (1 - fy));
  b[1] = b[1] + c * (fx * (1 - fy));
  b[W] = b[W] + c * ((1 - fx) * fy);
  b[W + 1] = b[W + 1] + c * (fx * fy);
}
void line(V a, V b, V c) {
  V d = b - a;
  float l = max(abs(d.x), abs(d.y));
  if (l < .001)
    return;
  int n = ceil(l);
  d = d * (1.f / n);
  c = c * (l / n);
  for (int j = 0; j < n; j++)
    dot(a + d * (j + .5), c);
}
void glow(V p, V c, float sx, float sy) {
  int x0 = max(0, int(origin.x + p.x - sx * 3)), x1 = min(W, int(origin.x + p.x + sx * 3 + 1));
  int y0 = max(0, int(origin.y + p.y - sy * 3)), y1 = min(H, int(origin.y + p.y + sy * 3 + 1));
  float xs[W];
  for (int x = x0; x < x1; x++) {
    float u = (x - p.x - origin.x) / sx;
    xs[x] = expf(-u * u);
  }
  for (int y = y0; y < y1; y++) {
    float v = (y - p.y - origin.y) / sy;
    V cc = c * expf(-v * v);
    for (int x = x0; x < x1; x++) {
      auto &a = img[y * W + x];
      a = a + cc * xs[x];
    }
  }
}
void flare(V p, float k) {
  if (k < .001)
    return;
  glow(p, accent * (.18 * k), 475, 11);
  glow(p, accent * (.7 * k), 285, 1.28);
  glow(p, ice * (1.65 * k), 85, 2.3);
  glow(p, white * (4 * k), 12, 12);
  glow(p, cyan * (.37 * k), 52, 52);
}
struct Ring {
  float a, b, spin, sc, depth;
  V pt(float r, float phase) {
    V p = pol(r, phase + spin);
    p = {p.x, p.y * cosf(a), p.y * sinf(a) + depth};
    p = {p.x * cosf(b) + p.z * sinf(b), p.y, p.z * cosf(b) - p.x * sinf(b)};
    return p * (sc * 1170 / (1170 - p.z));
  }
  void arc(float r, float start, float len, V c, int w = 1) {
    if (len < .0001)
      return;
    int n = ceil(r * len * .32 + 3);
    for (int u = 0; u < w; u++) {
      float rr = r + u - .5 * (w - 1);
      V p = pt(rr, start);
      for (int i = 1; i <= n; i++) {
        V q = pt(rr, start + len * i / n);
        line(p, q, c);
        p = q;
      }
    }
  }
  void ticks(float r, float step, int n, float l, V c, int major = 5, float offset = 0) {
    for (int i = 0; i < n; i++) {
      float s = step * i + offset, h = i % major ? l : l * 2.4;
      line(pt(r, s), pt(r + h, s), c * (i % major ? .48 : 1.4));
    }
  }
};
struct P {
  float a, b, c, d, e;
};
const vector<P> rng = []() {
  mt19937 mt(3224);
  uniform_real_distribution<float> rand(0, 1);
  vector<P> r;
  for (int i = 0; i < 180000; i++)
    r.push_back({rand(mt), rand(mt), rand(mt), rand(mt), rand(mt)});
  return r;
}();
#include "opening.inc"
#include "character.inc"
#include "breeze.inc"
#include "ivory.inc"
extern "C" void render(V *buf, float T) {
  img = buf;
  float t = max(0.f, (T - 3.14f) / 1.16f);
  float born = sm(0, .46, t), close = sm(3.09, 3.80, t), end = sm(3.52, 4.10, t), live = 1 - close;
  float start = sm(.1, 1.14, t), pop = hump(t, .54, .11), ping = hump(t, 3.19, .126);
  float scale = (.22 + .78 * eout((t - .32) / 1.39)) * (1 + .028 * sin(t * 2.14)) * (1 - .21 * close);
  auto h = rig::Pose(T).hand();
  V palm = {h.x, h.y, 0};
  float gather = sm(.33, 3.55, T), lift = sm(3.68, 5.19, T), home = sm(6.56, 7.66, T);
  origin =
      mix(mix(mix({960, 556, 0}, palm, gather), {537, 326, 0}, lift), {960, 556 + 44 * end, 0}, home);
  scale *= .748 + .11 * home;
  sparks(T, palm);
  V nothing = {0, 0, 0};
  glow(nothing, V{.005, .005, .006}, 1320, 840);
  vortex(T);
  if (T < 3.14)
    return;
  glow(nothing, V{.022, .023, .025} * (born * (1 - .68 * end)), 645, 452);
  glow({0, -320, 0}, V{.014, .014, .016} * start * live, 537, 362);
  for (int i = 0; i < 3050; i++) {
    P p = rng[i];
    float a = p.a * tau + .06 * t * (p.b - .4), distance = (28 + 1060 * p.b) * (.95 + .018 * t);
    float pull = sm(.13, .66, t - .17 * p.c), eject = sm(3.19, 4.72, t - .36 * p.e);
    distance *= 1 + (1 - pull) * (.35 + p.e) + eject * p.c * .9;
    V pt = pol(distance, a);
    float alpha = (.07 + .9 * powf(p.c, 7)) * (.55 + .45 * cosf(t * (p.c * 3) + p.d * 61)) *
                  (.21 + .79 * live) * born;
    V k = (i % 15 == 0 ? gold : cyan) * alpha;
    float l = (hump(t, .45 + .17 * p.c, .15) * 65 + hump(t, 3.57 + p.e * .47, .32) * 22) * p.e;
    line(pt, pt + pol(1 + l, a), k * (1 / (1 + l * .11)));
    if (i % 77 == 0)
      glow(pt, k * .32, 2.9, 2.9);
  }
  // Far-field etchings and an expanding, optically thin wavefront.
  for (int i = 0; i < 4; i++) {
    float x = (t - (i < 2 ? .47 : 3.12) - .15 * (i % 2)) / (i < 2 ? 1.37 : 1.94);
    if (x > 0 && x < 1) {
      float r = 26 + 1050 * (1 - powf(1 - x, 2.1));
      Ring k = {0, 0, 0, 1, 0};
      k.arc(r, 0, tau, cyan * (.32 * powf(1 - x, 3)));
      k.arc(r + 3, 0, tau, blue * (.08 * (1 - x)));
    }
  }
  if (t < 3.98) {
    float open = (1 - sm(.22, 1.91, t)), a = .115 * sin(1.6 * t) + open * 1.19,
          b = .105 * cos(t * 1.7) - open * .41;
    float drive = 2.68 * (1 - expf(-2.4 * t)) + .16 * t + .62 * close;
    float show = sm(.34, 1.08, t) * live;
    Ring far = {a * .35f, b * .4f, -.025f * t, .89f, 0};
    for (int j = 0; j < 3; j++) {
      float r = 384 + j * 69;
      far.arc(r, 0, tau, cyan * (show * .06));
      far.ticks(r, tau / 180, 180, 2, cyan * (show * .11));
    }
    for (int i = 0; i < 48; i++) {
      float v = tau * i / 48;
      line(far.pt(323, v), far.pt(618, v), cyan * (show * (i % 6 ? .014 : .063)));
    }
    for (int i = 0; i < 6; i++) {
      float k = sm(.08 + i * .069, .73 + i * .102, t) * live;
      if (k < .001)
        continue;
      float spread = (1 - eout((t - .05 - i * .084) / 1.29));
      Ring o = {a + spread * (i % 2 ? -.79f : .48f), b + spread * (i % 3 - .98f),
                float((i % 2 ? 1 : -1) * (drive * (1 + i * .25) + spread * 1.35) + i * .45),
                scale * (1 + spread * .87f), float((i - 2) * 8)};
      float r = 226 + i * 18;
      o.arc(r, 0, tau, cyan * (.21 * k));
      o.arc(r + 3, 0, tau, blue * (.22 * k));
      int n = 5 + i;
      for (int j = 0; j < n; j++) {
        float an = tau * j / n, len = tau / n;
        float h = rng[i * 44 + j].b;
        o.arc(r + 6, an, len * (.21 + .65 * h),
              (i == 2 && j % 3 == 1 ? gold : (i == 4 && j % 3 == 0 ? accent : (i % 2 ? ice : cyan))) *
                  (k * (.11 + .75 * h)),
              i == 0   ? 3
              : i == 2 ? 2
                       : 1);
        o.arc(r + 10, an, len * .83, blue * (k * (.056 + .22 * h)), 4);
        if (h > .50)
          o.arc(r + 10, an, len * .086, ice * (k * 1.21), 2);
        if (i % 2 == 0) {
          V g = o.pt(r + 6, an);
          glow(g, (i == 2 ? gold : accent) * (.74 * k * h), 3, 3);
          glow(g, (i == 2 ? gold : accent) * (.19 * k * h), 12, 12);
        }
      }
      if (i == 1 || i == 4 || i == 5)
        o.ticks(r - 2, tau / (i == 4 ? 360 : 180), i == 4 ? 360 : 180, i == 4 ? -7 : -4,
                ice * (k * (i == 4 ? .78 : .43)), 10);
      if (i == 3)
        for (int j = 0; j < 78; j++) {
          float q = tau * j / 78;
          o.arc(r - 4, q, tau / 78 * .84, (j % 26 < 5 ? cyan : blue) * (k * (j % 26 < 5 ? .62 : .13)), 7);
        }
    }
    Ring fix = {a * .31f, b * .31f, 0, scale, 0};
    for (int i = 0; i < 4; i++) {
      float ag = i * pi * .5;
      for (int j = 0; j < 3; j++) {
        V u = fix.pt(346 + j * 7, ag);
        line(u, fix.pt(351 + j * 7, ag - .014), gold * (show * 1.5));
        line(u, fix.pt(351 + j * 7, ag + .014), gold * (show * 1.5));
      }
      fix.arc(336, ag - .18, .36, cyan * (.72 * show));
      fix.arc(338, ag - .04, .08, ice * show, 2);
    }
    float unfold = sm(.45, 1.86, t);
    float core = (.19 + .81 * unfold) * scale;
    float activity = sm(.24, .95, t) * live * (1 - sm(3.29, 3.62, t));
    float twist = 1.83 * t + .18 * sin(3 * t);
    if (activity > .001) {
      // Layered fluid filaments. The waves have different phase velocities on each toroidal
      // cross-section.
      for (int j = 0; j < 164; j++) {
        float b = tau * j / 164, v = sin(b + 1.2 * t), u = cos(b + 1.2 * t);
        V last = {};
        for (int i = 0; i <= 860; i++) {
          float q = tau * i / 860;
          float y = sin(3 * q - t * 2.13 + .75 * u), f = cos(5 * q + t * 1.84 + v * .84);
          float r = 177 + 18 * y + 10 * f + (22 + 10 * cos(4 * q + t)) * u + 5 * sin(9 * q - 3 * t + b);
          float z = 42 * v + 20 * cos(3 * q - t * 2.13) + 12 * sin(4 * q + t * .8);
          V p = pol(r, q + .18 * t);
          p.y = p.y * cosf(a) + z * sinf(a);
          p.x = p.x * cosf(.7 * b * .0 - open * .33) + z * open * .3;
          p = p * (core * 950 / (950 - z));
          float d = (.48 + .52 * cos(4 * q + t + b * .3));
          V tint = mix(blue, aqua, .52 + .47 * sin(2 * q - 2 * t + u));
          if (j % 17 == 0)
            tint = accent;
          if (i)
            line(last, p,
                 tint * (activity * (.043 + .094 * d) * (.65 + .35 * v) * (j % 14 == 0 ? 3 : 1)));
          last = p;
        }
      }
      for (int j = 0; j < 92000; j++) {
        P p = rng[j];
        float q = p.a * tau + twist * (.42 + .18 * p.d), m = p.b * tau + t * 1.2, u = cosf(m),
              v = sinf(m);
        float y = sinf(3 * q - t * 2.13 + .75 * u), f = cosf(5 * q + t * 1.84 + v * .84);
        float r =
            177 + 18 * y + 10 * f + (22 + 10 * cosf(4 * q + t)) * u + 5 * sinf(9 * q - 3 * t + p.b * tau);
        float z = 42 * v + 20 * cosf(3 * q - t * 2.13) + 12 * sinf(4 * q + t * .8);
        float dust = p.c * p.c;
        r += (p.e - .5) * dust * 166;
        r += powf(1 - unfold, 3) * (p.d - .35) * 410;
        V g = pol(r, q + .18 * t);
        g.y = g.y * cosf(a) + z * sinf(a);
        g.x = g.x * cosf(-open * .33) + z * open * .3;
        g = g * (core * 950 / (950 - z));
        float power = (.048 + 1.1 * powf(p.d, 9)) * (.67 + .33 * v) *
                      (.61 + .39 * sinf(p.e * 98 + t * 4)) * (1 - .6 * dust);
        dot(g, (j % 12 == 0 ? accent : mix(blue, ice, .57 + .43 * sinf(2 * q - 2 * t + u))) *
                   (activity * power * 1.6));
      }
      Ring inn = {.08f * sin(t * 2.f), .04f * cos(t), .23f * t, core, 0};
      inn.arc(111, 0, tau, cyan * (activity * .52));
      inn.arc(118, 0, tau, blue * (activity * .38));
      inn.ticks(120, tau / 120, 120, 2.8, cyan * (activity * .71));
      for (int i = 0; i < 6; i++) {
        float q = i * tau / 6;
        inn.arc(107, q, .47, ice * (activity * .65));
        inn.arc(104, q, .09, gold * activity, 2);
      }
    }
    for (int i = 0; i < 2; i++) {
      V p = fix.pt(272, twist * 1.28 + pi * i);
      glow(p, accent * (show * .38), 28, 28);
      glow(p, ice * (show * 1.5), 7, 5);
      glow(p, accent * (show * .8), 102, 1.4);
    }
  }
  float ign = hump(t, .49, .265);
  glow(nothing, ice * (ign * 2.4), 6 + 7 * ign, 6 + 7 * ign);
  glow(nothing, cyan * (ign * .48), 84, 84);
  flare(nothing, pop * 1.4 + ping * .54);
  glow(nothing, cyan * (.071 * sm(1.47, 2.51, t) * live), 129, 129);
}
