#include <zlib.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
int expand(const uint8_t *src, int size, uint8_t *history, uint8_t *out, int bytes) {
  uLongf n = bytes;
  if (uncompress(out, &n, src, size) != Z_OK || n != bytes)
    return 0;
  for (int i = 0; i < bytes; i++)
    out[i] ^= history[i];
  memcpy(history, out, bytes);
  return 1;
}
