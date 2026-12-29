///|
/// Threefry2x32: two 32-bit counter words, two 32-bit key words, twenty
/// rounds — the exact counter-based cipher kernel used by `jax.random`.
struct Threefry2x32 {
  ctr : FixedArray[UInt32]
  key : FixedArray[UInt32]
  out : FixedArray[UInt32]
  pos : FixedArray[Int32]
}

///|
/// Evaluate the stateless JAX-compatible `threefry2x32` block function on
/// `(k0, k1)` and counter `(c0, c1)`.
pub fn threefry2x32_block(
  k0 : UInt32,
  k1 : UInt32,
  c0 : UInt32,
  c1 : UInt32,
) -> (UInt32, UInt32) {
  let ks : FixedArray[UInt32] = [k0, k1, PARITY32 ^ k0 ^ k1]
  let rot : FixedArray[Int32] = [13, 15, 26, 6, 17, 29, 16, 24]
  let mut x0 = c0 + ks[0]
  let mut x1 = c1 + ks[1]
  for r = 0; r < 20; r = r + 1 {
    x0 = x0 + x1
    x1 = rotl32(x1, rot[r % 8]) ^ x0
    if (r + 1) % 4 == 0 {
      let s = (r + 1) / 4
      x0 = x0 + ks[s % 3]
      x1 = x1 + ks[(s + 1) % 3] + s.reinterpret_as_uint()
    }
  }
  (x0, x1)
}

///|
/// A generator with the key `k0`, `k1` and a zero counter.
pub fn Threefry2x32::with_key(k0 : UInt32, k1 : UInt32) -> Threefry2x32 {
  {
    ctr: FixedArray::make(2, 0U),
    key: [k0, k1],
    out: FixedArray::make(2, 0U),
    pos: [2],
  }
}

///|
/// A generator keyed from eight bytes.
pub fn Threefry2x32::new(seed : BytesView) -> Threefry2x32 {
  let w = @bits.seed_words(seed, 1)[0]
  Threefry2x32::with_key(w.to_uint(), (w >> 32).to_uint())
}

///|
/// Derive an independent parallel substream indexed by `stream_id`.
pub fn Threefry2x32::stream(
  self : Threefry2x32,
  stream_id : UInt64,
) -> Threefry2x32 {
  let (k0, k1) = threefry2x32_block(
    self.key[0],
    self.key[1],
    stream_id.to_uint(),
    (stream_id >> 32).to_uint(),
  )
  Threefry2x32::with_key(k0, k1)
}

///|
/// Fold integer `data` into the stream key, producing a new independent stream.
pub fn Threefry2x32::fold_in(
  self : Threefry2x32,
  data : UInt64,
) -> Threefry2x32 {
  self.stream(data)
}

///|
/// Split `self` into two statistically independent parallel streams.
pub fn Threefry2x32::split(self : Threefry2x32) -> (Threefry2x32, Threefry2x32) {
  (self.stream(0UL), self.stream(1UL))
}

///|
fn threefry2x32_fill(g : Threefry2x32) -> Unit {
  let (x0, x1) = threefry2x32_block(g.key[0], g.key[1], g.ctr[0], g.ctr[1])
  g.out[0] = x0
  g.out[1] = x1
  g.ctr[0] = g.ctr[0] + 1U
  if g.ctr[0] == 0U {
    g.ctr[1] = g.ctr[1] + 1U
  }
}

///|
/// Skip `n` 64-bit draws by stepping the counter.
pub fn Threefry2x32::advance(self : Threefry2x32, n : UInt64) -> Unit {
  let used = self.pos[0] % 2
  let at = (self.ctr[0].to_uint64() | (self.ctr[1].to_uint64() << 32)) * 2UL +
    used.to_uint64() +
    n * 2UL
  let block = at / 2UL
  let rest = (at % 2UL).to_int()
  self.ctr[0] = block.to_uint()
  self.ctr[1] = (block >> 32).to_uint()
  if rest == 0 {
    self.pos[0] = 2
  } else {
    threefry2x32_fill(self)
    self.pos[0] = rest
  }
}

///|
fn threefry2x32_word(g : Threefry2x32) -> UInt32 {
  if g.pos[0] >= 2 {
    threefry2x32_fill(g)
    g.pos[0] = 0
  }
  let v = g.out[g.pos[0]]
  g.pos[0] = g.pos[0] + 1
  v
}

///|
pub impl @contract.Rng for Threefry2x32 with fn next_u32(self) -> UInt32 {
  threefry2x32_word(self)
}

///|
pub impl @contract.Rng for Threefry2x32 with fn next_u64(self) -> UInt64 {
  (threefry2x32_word(self).to_uint64() << 32) |
  threefry2x32_word(self).to_uint64()
}

///|
pub impl @contract.Seeded for Threefry2x32 with fn from_seed(seed : BytesView) -> Threefry2x32 {
  Threefry2x32::new(seed)
}

///|
pub impl @contract.Seeded for Threefry2x32 with fn seed_size() -> Int32 {
  8
}

///|
/// Threefry4x32: four 32-bit counter words, two 32-bit key words, twenty
/// rounds.
struct Threefry4x32 {
  ctr : FixedArray[UInt32]
  key : FixedArray[UInt32]
  out : FixedArray[UInt32]
  pos : FixedArray[Int32]
}

///|
/// A generator with the key `k0`, `k1` and a zero counter.
pub fn Threefry4x32::with_key(k0 : UInt32, k1 : UInt32) -> Threefry4x32 {
  {
    ctr: FixedArray::make(4, 0U),
    key: [k0, k1],
    out: FixedArray::make(4, 0U),
    pos: [4],
  }
}

///|
/// A generator keyed from eight bytes.
pub fn Threefry4x32::new(seed : BytesView) -> Threefry4x32 {
  let w = @bits.seed_words(seed, 1)[0]
  Threefry4x32::with_key(w.to_uint(), (w >> 32).to_uint())
}

///|
/// Derive an independent parallel substream indexed by `stream_id`.
pub fn Threefry4x32::stream(
  self : Threefry4x32,
  stream_id : UInt64,
) -> Threefry4x32 {
  let base = (self.key[0].to_uint64() | (self.key[1].to_uint64() << 32)) ^
    (self.ctr[0].to_uint64() | (self.ctr[1].to_uint64() << 32))
  let mixed = mix64(base ^ mix64(stream_id))
  Threefry4x32::with_key(mixed.to_uint(), (mixed >> 32).to_uint())
}

///|
/// Fold integer `data` into the stream key, producing a new independent stream.
pub fn Threefry4x32::fold_in(
  self : Threefry4x32,
  data : UInt64,
) -> Threefry4x32 {
  self.stream(data)
}

///|
/// Split `self` into two statistically independent parallel streams.
pub fn Threefry4x32::split(self : Threefry4x32) -> (Threefry4x32, Threefry4x32) {
  (self.stream(0x243F6A8885A308D3UL), self.stream(0x13198A2E03707344UL))
}

///|
fn threefry4x32_block(
  ctr : FixedArray[UInt32],
  key : FixedArray[UInt32],
  out : FixedArray[UInt32],
) -> Unit {
  let ks : FixedArray[UInt32] = [
    key[0],
    key[1],
    0U,
    0U,
    PARITY32 ^ key[0] ^ key[1],
  ]
  let rot = threefry_rotations()
  let x = FixedArray::make(4, 0U)
  for i = 0; i < 4; i = i + 1 {
    x[i] = ctr[i] + ks[i]
  }
  for r = 0; r < 20; r = r + 1 {
    let a = rot[r % 8 * 2]
    let b = rot[r % 8 * 2 + 1]
    x[0] = x[0] + x[1]
    x[1] = rotl32(x[1], a % 32) ^ x[0]
    x[2] = x[2] + x[3]
    x[3] = rotl32(x[3], b % 32) ^ x[2]
    let t = x[1]
    x[1] = x[3]
    x[3] = t
    if (r + 1) % 4 == 0 {
      let s = (r + 1) / 4
      for i = 0; i < 4; i = i + 1 {
        x[i] = x[i] + ks[(s + i) % 5]
      }
    }
  }
  for i = 0; i < 4; i = i + 1 {
    out[i] = x[i]
  }
  ctr[0] = ctr[0] + 1U
  if ctr[0] == 0U {
    ctr[1] = ctr[1] + 1U
    if ctr[1] == 0U {
      ctr[2] = ctr[2] + 1U
      if ctr[2] == 0U {
        ctr[3] = ctr[3] + 1U
      }
    }
  }
}

///|
/// Skip `n` 64-bit draws by stepping the counter.
pub fn Threefry4x32::advance(self : Threefry4x32, n : UInt64) -> Unit {
  let used = self.pos[0] % 4
  let at = self.ctr[0].to_uint64() * 4UL + used.to_uint64() + n * 2UL
  let block = at / 4UL
  let rest = (at % 4UL).to_int()
  self.ctr[0] = block.to_uint()
  self.ctr[1] = (block >> 32).to_uint()
  if rest == 0 {
    self.pos[0] = 4
  } else {
    threefry4x32_block(self.ctr, self.key, self.out)
    self.pos[0] = rest
  }
}

///|
fn threefry4x32_word(g : Threefry4x32) -> UInt32 {
  if g.pos[0] >= 4 {
    threefry4x32_block(g.ctr, g.key, g.out)
    g.pos[0] = 0
  }
  let v = g.out[g.pos[0]]
  g.pos[0] = g.pos[0] + 1
  v
}

///|
pub impl @contract.Rng for Threefry4x32 with fn next_u32(self) -> UInt32 {
  threefry4x32_word(self)
}

///|
pub impl @contract.Rng for Threefry4x32 with fn next_u64(self) -> UInt64 {
  (threefry4x32_word(self).to_uint64() << 32) |
  threefry4x32_word(self).to_uint64()
}

///|
pub impl @contract.Seeded for Threefry4x32 with fn from_seed(seed : BytesView) -> Threefry4x32 {
  Threefry4x32::new(seed)
}

///|
pub impl @contract.Seeded for Threefry4x32 with fn seed_size() -> Int32 {
  8
}

///|
pub extend Threefry2x32 with @contract.Rng::{next_u64, next_u32, fill}

///|
pub extend Threefry2x32 with @contract.Seeded::{from_seed, seed_size}

///|
pub extend Threefry4x32 with @contract.Rng::{next_u64, next_u32, fill}

///|
pub extend Threefry4x32 with @contract.Seeded::{from_seed, seed_size}
