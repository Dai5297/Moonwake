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
