void vortex(float s) {
  V cool = {.12, 1.0, 2.35}, warm = {2.2, .78, .18}, silver = {1, 1, 1};
  float onset = sm(-.1, .56, s), out = 1 - sm(3.53, 4.51, s);
  float burst = hump(s, 3.73, .32), fall = sm(2.55, 3.78, s);
  float angle = .18 * s + .48 * s * s, tilt = .28 + .55 * sm(.45, 2.97, s) - .57 * fall;
  float ca = cosf(angle), sa = sinf(angle);
  V center = {0, 0, 0};
  if (out > .001) {
    // Six independent streams of dust, on an inclined disc with differential rotation.
    for (int id = 0; id < 180000; id++) {
      P p = rng[id];
      float u = p.a, arm = (id % 6) * tau / 6;
      float cloud = (p.b - .5f) * 2, width = powf(p.c, 3);
      float gather = sm(.02 + .38 * p.c, 2.17 + .33 * p.d, s);
      float radius = (54 + u * 1260) * (1 - .37 * gather);
      float phi = arm - 3.7 * sqrtf(u + .012) + .14 * s + .29 * s * s + .41 * gather / (u + .28) +
                  cloud * (.048 + .32 * width + .076 * cosf(8 * u + s * 2));
      float collapse = sm(2.26 + .63 * u + .16 * p.c, 3.74 + .32 * u, s);
      radius *= (1 - .974 * collapse);
      phi += collapse * (1.9 + 1.5 * u);
      float z =
          (p.d - .5f) * (56 + 426 * width + 40 * sin(7 * u + arm + s)) + 73 * sin(8 * u + arm - 1.65 * s);
      z *= 1 - collapse;
      V pt = pol(radius, phi);
      pt.y = pt.y * tilt + z;
      pt = rotate(pt, -.21 + .25 * sinf(1.34 * s) - .32 * collapse);
      float pers = 1550 / (1550 - z - .25 * pt.x);
      pt = pt * pers;
      // A traveling silk-like wave starts at each side of the frame.
      float x = (u - .5f) * 2470;
      float j = arm * .5 + .8 * s + .015 * z;
      float surface =
          155 * sin(x * .0038 + arm + 1.13 * s) + 115 * sin(x * .006 - 2.1 * s + j) + x * .18 + z * 1.27;
      V wave = {x + 66 * sinf(j), surface, 0};
      pt = mix(wave, pt, gather);
      float shine = .36 + .64 * powf(.5 + .5 * sinf(4.6 * s + 29 * p.d + 6 * arm + u * 25), 3);
      float power = (.073 + powf(p.e, 8) * 1.7) * (.86 + .33 * pers) * shine * (1 - .36 * width);
      power *= 1.55 * onset * out * (1 - .71 * collapse) * (.8 + .28 * gather);
      V col = (id % 31 == 1 ? warm : (id % 13 == 0 ? cool : silver)) * power;
      dot(pt, col);
      if (p.e > .978) {
        float r = 1.05 + 2.1 * p.c;
        glow(pt, col * .235, r, r);
        if (p.e > .9976)
          glow(pt, col * .052, 9, 9);
      }
      if (id % 11 == 0 && collapse > .002) {
        float k = collapse * (1 - collapse);
        line(pt, pt + V{pt.y - pt.x, -pt.x - pt.y, 0} * (.106f * k), col * .24);
      }
    }
    // Highlight a handful of narrow curved threads among the grains.
    for (int lane = 0; lane < 36; lane++) {
      float arm = (lane % 6) * tau / 6;
      P p = rng[lane * 54];
      V last = {};
      for (int j = 0; j < 940; j++) {
        float u = (j + .5) / 940;
        float r = (54 + u * 1260) * .63;
        float phi =
            arm - 3.7 * sqrtf(u + .012) + .14 * s + .29 * s * s + .41 / (u + .28) + (p.b - .5) * .17;
        V q = pol(r, phi);
        q.y = q.y * tilt + (p.d - .5) * 48 + 73 * sin(8 * u + arm - 1.65 * s);
        q = rotate(q, -.21 + .25 * sinf(1.34 * s));
        q = q * (1550 / (1550 - .25 * q.x));
        float alpha = sm(1.52, 2.28, s) * (1 - sm(2.37, 3.16, s)) * sin(pi * u) *
                      (.52 + .47 * cosf(u * 18 + s * 4 + lane));
        if (j)
          line(last, q, (lane % 6 == 1 ? cool : silver) * (.28 * alpha));
        last = q;
      }
    }
    glow(center, silver * (.05 * onset), 610, 310);
    glow(center, cool * (.035 * onset), 250, 115);
  }
  float dim = 1 - .74 * sm(3.78, 4.67, s) - .18 * sm(6.8, 8.42, s);
  for (int i = 0; i < 11550; i++) {
    P p = rng[i + 700];
    float chase = sm(1.53 + p.e * .87, 3.83 + .2 * p.e, s);
    float r = (90 + p.b * 1230) * (1 - .89 * chase * p.c);
    float a = p.a * tau + s * (p.d - .48) * .046 + chase * (.3 + p.c * .71);
    V pt = pol(r, a);
    float k =
        (.31 + .69 * powf(.5 + .5 * sinf(p.b * 78 + s * (p.d * 3.6)), 2)) * (.17 + powf(p.d, 8) * 1.38);
    V col = (i % 31 == 0 ? warm : i % 23 == 0 ? cool : silver) * (k * onset * dim);
    float streak = hump(s, 3.19 + .15 * p.e, .4) * (p.c * 42);
    V trail = pol(streak + 1, a - .46);
    line(pt, pt + trail, col * (1 / (1 + .15 * streak)));
    if (i % 19 == 0)
      glow(pt, col * .25, 2.6, 2.6);
    if (i % 154 == 0)
      glow(pt, col * .08, 8, 8);
  }
  float shine = onset * out * (.2 + .57 * sm(1.21, 2.57, s)) * (.86 + .14 * sin(7 * s));
  glow(center, white * (shine * 2), 4 + 4 * shine, 4 + 4 * shine);
  glow(center, cool * (.2 * shine), 60, 52);
  glow(center, silver * (shine * .64), 180, 1.1);
}
