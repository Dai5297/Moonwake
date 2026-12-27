// Silver ink on a light surface. Rigged arm and facial animation.
// Points rise in a volume above her hand, then accelerate toward the moving center.
void sparks(float s, V hand) {
  float on = sm(1.95, 3.61, s) * (1 - sm(6.58, 7.53, s));
  if (on <= 0)
    return;
  V save = origin;
  origin = {0, 0, 0};
  float a = on * (.52 + .28 * cosf(6 * s) + .28 * hump(s, 3.62, .3));
  glow(hand, accent * a, 34, 1.05);
  glow(hand, accent * a, 1.2, 34);
  glow(hand, accent * (a * .16), 17, 17);
  for (int j = 0; j < 2300; j++) {
    auto q = rng[3200 + j];
    float u = fmodf(q.a + s * (.26 + .31 * q.e), 1.f);
    float theta = 2.8 * s + q.b * tau + 5 * u;
    float r = (10 + q.d * 52 + sin(u * pi) * 136) * q.c;
    float z = cosf(theta) * r;
    V p = mix(hand, save, u) +
          V{r * sinf(theta), .30f * z - 48 * sinf(u * 3.14159f), z} * (1170 / (1170 - z));
    float intensity = on * sm(0, .22, u) * sm(1, .82, u) * (.07 + 1.23 * q.e * q.e) * sm(3.56, 4.68, s);
    dot(p, (j % 8 ? accent : ice) * intensity);
    if (j % 49 == 0)
      glow(p, accent * intensity * .28, 2, 2);
  }
  origin = save;
}
extern "C" void ivory(V *buf, const unsigned char *src, float s) {
  static thread_local vector<unsigned char> frame(W * 1080 * 3);
  rig::Pose pose(s);
  auto hand = pose.hand();
  if (s > .6 && s < 7.88) {
    copy(src, src + frame.size(), frame.data());
    rig::arm(frame.data(), src, pose);
    rig::expression(frame.data(), src, s);
    rig::breeze(frame.data(), s);
    src = frame.data();
  }
  const float reveal = sm(.60, 3.66, s), leave = sm(6.41, 7.87, s);
  float dim = sm(.0, .8, s) * (1 - sm(6.8, 7.96, s));
  float ripple[W], edge[W];
  for (int x = 0; x < W; x++) {
    ripple[x] = 115 * sinf(.0041 * x + s * .88) + 90 * sinf(.0026 * x - .97 * s);
    edge[x] = .042 * sinf(.027 * x + s * 1.84) + .015 * cosf(.057 * x - s * 3);
  }
  for (int y = 0; y < H; y++) {
    float band = sm(60, 146, y) * (1 - sm(875, 1109, y));
    float dy = .00036f * (y - 560) + .038f * cosf(.017 * y - 1.57 * s);
    float mist = .0008 * (y - 590);
    for (int x = 0; x < W; x++) {
      int i = x + W * y;
      V f = buf[i];
      float l = .27f * f.x + .58f * f.y + .15f * f.z;
      float blue = sat((f.z - f.x) * 2.42f), amber = sat((f.x - f.z) * 2.42f);
      V pigment = mix(mix({.98, .928, .87}, {1, .546, .201}, blue), {.34, .575, .91}, amber);
      l = sat(l * (.92f + .14f * l));
      float radial = (x - 910) * .00052f;
      float z = (y - 590 - ripple[x]) * .002f;
      float veil = dim * (.48f * (radial * radial + mist * mist) + .52f * sat(1 - z * z));
      V paper = V{1, 1, 1} - V{.091, .045, .012} * veil;
      if (band > 0 && x > 463 && reveal > 0 && leave < 1) {
        float d = (x - 455) * .00062f + dy + edge[x];
        float m = band * sm(d - .39f, d + .42f, reveal * 1.84f - .32f) *
                  sm(-.41f, .4f, 1.50f - d - 1.99f * leave);
        const unsigned char *c = src + 3 * (x + (y - 60) * W);
        V art = {(float)c[0], (float)c[1], (float)c[2]};
        float coverage = sm(463, 539, x) * sm(0, 37, 255.f - min(art.x, min(art.y, art.z)));
        V base = mix(paper, art * (1 / 255.f), m * coverage);
        float flash = hump(s, 3.78, .33) * .38f + hump(s, 6.85, .27) * .31f;
        float dist = (x - hand.x) * (x - hand.x) + (y - hand.y) * (y - hand.y);
        paper = mix(base, {.85, .964, 1}, sat(1 - dist / 68000.f) * flash);
        l *= 1 - .85f * m * sat((255.f - art.y) * .022f);
      }
      buf[i] = mix(paper, V{1, 1, 1} - pigment, l);
    }
  }
}
