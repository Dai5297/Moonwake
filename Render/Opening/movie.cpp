// Render the animated plate. Greeting, nickname and moon emblem are drawn by
// the application at playback time, keeping personal data out of the movie.
#include "core.cpp"
#include <cstdint>
#include <cstring>

static unsigned char src[1920 * 1080 * 3];
static V pixels[W * H];
static unsigned char rgb[W * H * 3];

int main() {
  if (fread(src, 1, sizeof src, stdin) != sizeof src)
    return 2;
  for (int f = 0; f < 618; f++) {
    const float s = f / 60.f;
    fill_n(pixels, W * H, V{0, 0, 0});
    render(pixels, s);
    for (auto &p : pixels) {
      p = {1 - expf(-p.x), 1 - expf(-p.y), 1 - expf(-p.z)};
    }
    ivory(pixels, src, s);
    int i = 0;
    for (const auto &p : pixels) {
      rgb[i++] = uint8_t(255 * sat(p.x) + .5f);
      rgb[i++] = uint8_t(255 * sat(p.y) + .5f);
      rgb[i++] = uint8_t(255 * sat(p.z) + .5f);
    }
    if (fwrite(rgb, 1, sizeof rgb, stdout) != sizeof rgb)
      return 3;
  }
  return 0;
}
