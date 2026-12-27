// PExEasy's own code, not WARDEN's: the key of a password-locked model file
// (item 251). PBKDF2 with HMAC-SHA-256 (RFC 8018, RFC 2104), as the
// browser's WebCrypto derives it, so that files locked in the app open in R
// and the other way round; SHA-256 follows FIPS 180-4. The cipher itself
// (AES-256-GCM) is the openssl package's (R/pex_lock_f.R). R's loop over
// openssl's HMAC takes about 30 microseconds a step, too slow for the
// 600,000 steps a locked file asks for; here they take a fraction of a
// second.
#include <Rcpp.h>
#include <cstdint>
#include <cstring>
#include <vector>

namespace {

const uint32_t K[64] = {
  0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4,
  0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe,
  0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f,
  0x4a7484aa, 0x5cb0a9dc, 0x76f988da, 0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7,
  0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc,
  0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b,
  0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070, 0x19a4c116,
  0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
  0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7,
  0xc67178f2};

inline uint32_t rotr(uint32_t x, int n) { return (x >> n) | (x << (32 - n)); }

// SHA-256 of the bytes given to update(), in final().
struct Sha256 {
  uint32_t h[8];
  uint8_t buf[64];
  uint64_t bytes;
  size_t fill;

  Sha256() { reset(); }

  void reset() {
    static const uint32_t start[8] = {0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a,
                                      0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19};
    std::memcpy(h, start, sizeof h);
    bytes = 0;
    fill = 0;
  }

  void block(const uint8_t* p) {
    uint32_t w[64];
    for (int i = 0; i < 16; i++) {
      w[i] = (uint32_t) p[4 * i] << 24 | (uint32_t) p[4 * i + 1] << 16 |
             (uint32_t) p[4 * i + 2] << 8 | (uint32_t) p[4 * i + 3];
    }
    for (int i = 16; i < 64; i++) {
      uint32_t s0 = rotr(w[i - 15], 7) ^ rotr(w[i - 15], 18) ^ (w[i - 15] >> 3);
      uint32_t s1 = rotr(w[i - 2], 17) ^ rotr(w[i - 2], 19) ^ (w[i - 2] >> 10);
      w[i] = w[i - 16] + s0 + w[i - 7] + s1;
    }
    uint32_t a = h[0], b = h[1], c = h[2], d = h[3], e = h[4], f = h[5], g = h[6],
             k = h[7];
    for (int i = 0; i < 64; i++) {
      uint32_t t1 = k + (rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25)) + ((e & f) ^ (~e & g)) +
                    K[i] + w[i];
      uint32_t t2 = (rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22)) + ((a & b) ^ (a & c) ^ (b & c));
      k = g;
      g = f;
      f = e;
      e = d + t1;
      d = c;
      c = b;
      b = a;
      a = t1 + t2;
    }
    h[0] += a;
    h[1] += b;
    h[2] += c;
    h[3] += d;
    h[4] += e;
    h[5] += f;
    h[6] += g;
    h[7] += k;
  }

  void update(const uint8_t* p, size_t n) {
    bytes += n;
    while (n > 0) {
      size_t take = 64 - fill < n ? 64 - fill : n;
      std::memcpy(buf + fill, p, take);
      fill += take;
      p += take;
      n -= take;
      if (fill == 64) {
        block(buf);
        fill = 0;
      }
    }
  }

  void final(uint8_t out[32]) {
    uint64_t bits = bytes * 8;
    buf[fill++] = 0x80;
    if (fill > 56) {
      std::memset(buf + fill, 0, 64 - fill);
      block(buf);
      fill = 0;
    }
    std::memset(buf + fill, 0, 56 - fill);
    for (int i = 0; i < 8; i++) buf[56 + i] = (uint8_t) (bits >> (56 - 8 * i));
    block(buf);
    fill = 0;
    for (int i = 0; i < 8; i++) {
      out[4 * i] = (uint8_t) (h[i] >> 24);
      out[4 * i + 1] = (uint8_t) (h[i] >> 16);
      out[4 * i + 2] = (uint8_t) (h[i] >> 8);
      out[4 * i + 3] = (uint8_t) h[i];
    }
  }
};

// HMAC-SHA-256 with its key's inner and outer blocks absorbed once.
struct Hmac {
  Sha256 inner, outer;

  Hmac(const uint8_t* key, size_t n) {
    uint8_t k[64] = {0};
    if (n > 64) {
      Sha256 s;
      s.update(key, n);
      s.final(k);
    } else if (n > 0) {
      std::memcpy(k, key, n);
    }
    uint8_t pad[64];
    for (int i = 0; i < 64; i++) pad[i] = k[i] ^ 0x36;
    inner.update(pad, 64);
    for (int i = 0; i < 64; i++) pad[i] = k[i] ^ 0x5c;
    outer.update(pad, 64);
  }

  // `msg` is read in full before `out` is written, so they may be the same.
  void mac(const uint8_t* msg, size_t n, uint8_t out[32]) const {
    Sha256 i = inner;
    i.update(msg, n);
    uint8_t ih[32];
    i.final(ih);
    Sha256 o = outer;
    o.update(ih, 32);
    o.final(out);
  }
};

}  // namespace

// PBKDF2-HMAC-SHA-256 of `password` and `salt`, `iterations` steps, `length`
// bytes. No random numbers.
// [[Rcpp::export(rng = false)]]
Rcpp::RawVector pex_pbkdf2_sha256_cpp(Rcpp::RawVector password, Rcpp::RawVector salt,
                                      int iterations, int length) {
  if (iterations < 1) Rcpp::stop("the number of iterations must be at least 1");
  if (length < 1 || length > 1024) Rcpp::stop("the key must have 1 to 1024 bytes");
  const uint8_t* pw = password.size() > 0 ? (const uint8_t*) RAW(password) : nullptr;
  Hmac prf(pw, password.size());
  std::vector<uint8_t> msg(salt.size() + 4);
  if (salt.size() > 0) std::memcpy(msg.data(), RAW(salt), salt.size());
  Rcpp::RawVector out(length);
  uint8_t u[32], t[32];
  int done = 0;
  for (uint32_t index = 1; done < length; index++) {
    size_t at = salt.size();
    msg[at] = (uint8_t) (index >> 24);
    msg[at + 1] = (uint8_t) (index >> 16);
    msg[at + 2] = (uint8_t) (index >> 8);
    msg[at + 3] = (uint8_t) index;
    prf.mac(msg.data(), msg.size(), u);
    std::memcpy(t, u, 32);
    for (int i = 1; i < iterations; i++) {
      prf.mac(u, 32, u);
      for (int j = 0; j < 32; j++) t[j] ^= u[j];
      if ((i & 0xffff) == 0) Rcpp::checkUserInterrupt();
    }
    int take = length - done < 32 ? length - done : 32;
    std::memcpy(RAW(out) + done, t, take);
    done += take;
  }
  return out;
}
