// Spring-like travelling waves along a few loose, silver strands. Each strand's
// base stays at the braid, and its loose tip lags the rising hand.
namespace rig {
void breeze(B *dst, float s) {
  float gust = (.5f - .47f * cosf(tau * s / 6));
  for (int j = 0; j < 11; j++) {
    float phase = (j % 4) * .39f, root = 1515 + (j % 3) * 13;
    for (int x = root; x < 1920; x++) {
      float u = (x - root) / (1920 - root), f = s - 1.1f * u;
      float y = 393 + (j % 3) * 8 + u * (j < 6 ? -50 + 6 * j : 60 + 9 * (j - 6)) +
                sinf(5.64f * u + .47f * phase) * 72 * u +
                u * (31 * sinf((tau * 5 / 12) * f + phase) - 94 * gust) + 15 * sinf(6.7f * u + j) * u;
      float z = sin(4 * u + phase + (tau * 4 / 12) * s);
      float w = (j % 3 == 0 ? 3.7f : 1.14f) * (1 + .23f * z) * sm(0, .27, u);
      for (int b = int(y) - 7; b <= int(y) + 7; b++) {
        float t = b - y;
        float alpha = sm(w + .75, w - .24, abs(t)) * sm(.0, .21, u);
        V col = mix({142, 150, 177}, {254, 255, 255}, sm(w, .02f, abs(t + .58f)));
        put(dst, x, b, mix(load(dst, x, b), col, alpha * (j % 3 == 0 ? .85f : .54f)));
      }
    }
  }
}
} // namespace rig
