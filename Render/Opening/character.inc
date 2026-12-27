// Articulated cel rig. Coordinates are in 1920x1080 camera space.
// Segments rotate about their joints, with inertia in the wrist and an independent
// finger-side tilt. Painted armor hides the elbow bearing behind the moving plate.
namespace rig {
struct Pt {
  float x, y;
};
struct Pose {
  float elbow, wrist, tilt;
  Pose(float s) {
    elbow = -.198f + .277f * sm(1.54, 3.77, s) - .146f * sm(3.77, 4.19, s) + .175f * sm(4.18, 5.48, s) -
            .124f * sm(5.53, 6.51, s) - .159f * sm(6.48, 7.96, s);
    wrist = .162f - .287f * sm(1.96, 3.73, s) + .244f * sm(3.81, 4.43, s) - .285f * sm(4.44, 5.64, s) +
            .183f * sm(5.69, 6.82, s) - .106f * sm(6.82, 7.95, s);
    tilt = .25f * sinf(1.65f * s + .57f);
  }
  Pt hand() const {
    float x = -113 * cosf(tilt), y = -93;
    float a = cosf(wrist), b = sinf(wrist);
    Pt p = {x * a - y * b - 165, x * b + y * a - 242};
    a = cosf(elbow);
    b = sinf(elbow);
    return {942 + p.x * a - p.y * b, 954 + p.x * b + p.y * a};
  }
};
using B = unsigned char;
V load(const B *src, int x, int y) {
  auto c = src + 3 * (y * W + x);
  return {(float)c[0], (float)c[1], (float)c[2]};
}
void put(B *dst, int x, int y, V c) {
  B *p = dst + 3 * (y * W + x);
  p[0] = min(255.f, max(0.f, c.x + .5f));
  p[1] = min(255.f, max(0.f, c.y + .5f));
  p[2] = min(255.f, max(0.f, c.z + .5f));
}
V tap(const B *src, float x, float y) {
  int i = x, j = y;
  float a = x - i, b = y - j;
  return mix(mix(load(src, i, j), load(src, i + 1, j), a),
             mix(load(src, i, j + 1), load(src, i + 1, j + 1), a), b);
}
struct Cut {
  float xl[560], xr[560];
  Cut(initializer_list<Pt> path) {
    for (int y = 0; y < 560; y++) {
      xl[y] = 1000;
      xr[y] = -1000;
    }
    Pt prev = *(path.end() - 1);
    for (Pt p : path) {
      for (int y = ceilf(min(p.y, prev.y)); y < max(p.y, prev.y); y++) {
        float x = p.x + (prev.x - p.x) * (y - p.y) / (prev.y - p.y);
        xl[y] = min(xl[y], x);
        xr[y] = max(xr[y], x);
      }
      prev = p;
    }
  }
  float mask(float x, float y) const {
    if (y < 1 || y >= 558)
      return 0;
    int i = y;
    float u = y - i;
    return sat(min(x - ((1 - u) * xl[i] + u * xl[i + 1]), ((1 - u) * xr[i] + u * xr[i + 1]) - x) + .5f);
  }
};
static const Cut fingers{{70, 19},   {207, 19},  {321, 71},  {337, 117}, {342, 137}, {336, 154},
                         {319, 167}, {287, 168}, {208, 162}, {120, 128}, {66, 55}};
static const Cut sleeve{{280, 127}, {338, 126}, {345, 129}, {353, 135}, {376, 173}, {377, 183},
                        {407, 224}, {446, 252}, {456, 271}, {500, 299}, {510, 311}, {510, 317},
                        {522, 322}, {535, 342}, {546, 373}, {550, 417}, {525, 469}, {514, 501},
                        {508, 504}, {451, 445}, {440, 422}, {404, 385}, {393, 372}, {372, 359},
                        {322, 258}, {284, 189}, {270, 174}};
void arm(B *dst, const B *src, const Pose &p) {
  float co = cosf(p.elbow), si = sinf(p.elbow), c = cosf(p.wrist), d = sinf(p.wrist);
  float turn = 1 / cosf(p.tilt);
  for (int j = 0; j < 544; j++) {
    for (int i = 5; i < 570; i++) {
      V color = load(src, 460 + i, 504 + j);
      float mask = max(sleeve.mask(i, j), fingers.mask(i, j));
      if (i > 165 && i < 190 && j < 54)
        mask = 1;
      if (i > 268 && i < 288 && j > 157 && j < 184)
        mask = 1;
      // Under the pauldron the arm continues as a round steel articulation.
      if (mask > 0) {
        V back = {254, 254, 254};
        float dx = i - 497.f, dy = j - 380.f, rad = hypotf(dx, dy);
        if (rad < 69) {
          float l = 210 - 36 * dy / 70 - 40 * dx / 70 - 45 * powf(rad / 69, 4);
          back = mix(V{56, 59, 69}, V{l, l + 3, l + 12}, sm(69, 66, rad));
        }
        color = mix(color, back, mask);
      }
      float x = (i - 482) * co + (j - 390) * si + 482, y = -(i - 482) * si + (j - 390) * co + 390;
      float a = sleeve.mask(x, y);
      if (a > 0)
        color = mix(color, tap(src, x + 460, y + 504), a);
      float u = ((x - 317) * c + (y - 148) * d) * turn + 317, v = -(x - 317) * d + (y - 148) * c + 148;
      float b = fingers.mask(u, v);
      if (b > 0)
        color = mix(color, tap(src, u + 460, v + 504), b);
      put(dst, 460 + i, 504 + j, color);
    }
  }
}
float blink(float s, float t) { return sm(t - .092f, t, s) * (1 - sm(t + .044f, t + .20f, s)); }
float within(float v, float a, float b) { return sm(a - 1, a + .6, v) * sm(b + 1, b - .6, v); }
void expression(B *dst, const B *src, float s) {
  float shut = blink(s, 3.14) + blink(s, 5.76) + blink(s, 6.93);
  float look = sm(3.68, 4.83, s) - sm(6.43, 7.65, s);
  float spark = hump(s, 4.11, .33) + .84 * hump(s, 6.14, .36);
  const V lash = {29, 27, 45}, skin = {240, 227, 227};
  // Draw curved lids and corneal highlights independently for both eyes.
  for (int k : {0, 1}) {
    float ox = k ? 1186 : 1228, oy = k ? 364 : 333, w = k ? 16 : 48;
    for (int y = oy - 37; y < oy + 15; y++)
      for (int x = ox - 6; x < ox + w + 7; x++) {
        float u = (x - ox) / w;
        float up = oy - u * (k ? 10 : 27) - (k ? 3 : 4) * sinf(pi * u);
        float down = oy + (k ? 10 : 6) - u * (k ? 17 : 26) + 6 * sinf(pi * u);
        float m = sm(-.06, .14, u) * sm(1.10, .87, u);
        V base = load(src, x, y);
        if (u > .18 && u < .87 && y > up + 1 && y < down - 1) {
          V iris = load(src, x, y);
          float bright = sat((iris.z - iris.x - 9) / 48.f) * look;
          base = mix(base, tap(src, x - .7f * look, y + 2.4f * look), bright);
        }
        float cover = sm(-.4, .4, up + (down - up + 5) * shut - y) * sm(up - 6, up - 1, y);
        if (shut > .001) {
          float h = up + shut * (down - up - 1);
          float strength = sm(0, .27, shut);
          V lid = mix(V{197, 171, 180}, skin, sm(up - 5, down, y));
          base = mix(base, lid, m * strength * max(cover, within(y, up - 3, h)));
          base = mix(base, lash, sm(2.2, .58, abs(y - h)) * m * strength);
        }
        float hx = k ? 1195 : 1248, hy = k ? 361 : 321;
        float light = hump(x, hx + look, 1.5) * hump(y, hy - 2.4 * look, 1.5);
        base = mix(base, {252, 255, 255}, spark * light * (1 - shut));
        put(dst, x, y, base);
      }
  }
  // Vowel impulses are aligned with the measured stress peaks of this take.
  float t = s - 3.9f;
  float jaw = .83 * hump(t, .837, .072) + .98 * hump(t, 1.061, .083) + .40 * hump(t, 1.22, .055) +
              .46 * hump(t, 1.376, .057) + .38 * hump(t, 1.48, .041) + .46 * hump(t, 1.582, .062) +
              1.06 * hump(t, 1.88, .108) + .48 * hump(t, 2.217, .09) + .46 * hump(t, 2.386, .135);
  float oo = sm(2.04, 2.26, t) * (1 - sm(2.4, 2.63, t));
  if (jaw > .006) {
    for (int x = 1215; x < 1259; x++) {
      float u = (x - 1216) / 40.f, v = (u - .4f) * (.94f + oo * .72f) + .4f;
      if (v < 0 || v > 1)
        continue;
      float mid = 421.7 - 24 * u - 2.1 * sinf(tau * u);
      float bow = powf(max(0.f, sinf(pi * v)), .76);
      float h = jaw * 10 * bow;
      for (int y = 390; y < 441; y++) {
        float z = y - mid + .22f * h;
        V base = load(src, x, y);
        V inside = mix(V{74, 30, 44}, V{181, 89, 103}, sm(.38, .9, z / max(.1f, h)));
        inside = mix(inside, {255, 245, 239}, sm(3, 9, h) * sm(2.3, .6, z) * .87);
        base = mix(base, inside, within(z, -.85, h) * sat(h));
        base = mix(base, {160, 87, 96}, sm(1.6, .18, abs(z - h)) * sat(h) * .9);
        base = mix(base, {248, 196, 195}, sm(2.4, .22, abs(z - h - 2.25)) * sat(h) * bow);
        put(dst, x, y, base);
      }
    }
  }
}
} // namespace rig
