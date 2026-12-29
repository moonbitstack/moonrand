///|
/// The seeding recurrence the ranlux bases use: a 32-bit linear congruential
/// generator over the prime 2^31-1, its values taken as the state words and
/// zeros replaced by one.
fn ranlux_fill(seed : BytesView, n : Int32, bits : Int32) -> FixedArray[UInt64] {
  let w = @bits.seed_words(seed, 1)[0]
  let mut x = w % 2147483563UL
  if x == 0UL {
    x = 1UL
  }
  let mask = if bits == 24 { 0xFFFFFFUL } else { 0xFFFFFFFFFFFFUL }
  let out = FixedArray::make(n, 1UL)
  for i = 0; i < n; i = i + 1 {
    x = 40014UL * x % 2147483563UL
    let v = x & mask
    out[i] = if v == 0UL { 1UL } else { v }
  }
  out
}

///|
/// Ranlux24: subtract-with-borrow over 24-bit words, 24 of them with a lag of
/// ten, and all but one in 223 of each block thrown away. The discard is what
/// turns a weak linear recurrence into something that passes the tests.
struct Ranlux24 {
  s : FixedArray[UInt32]
  i : FixedArray[Int32]
  carry : FixedArray[UInt32]
}

///|
/// A generator over the 24 state words.
pub fn Ranlux24::from_state(s : FixedArray[UInt32]) -> Ranlux24 {
  if s.length() != 24 {
    abort("Ranlux24: state is 24 words")
  }
  { s, i: [0], carry: [0], }
}

///|
/// A generator from eight bytes, seeded the way the reference does.
pub fn Ranlux24::new(seed : BytesView) -> Ranlux24 {
  let w = ranlux_fill(seed, 24, 24)
  let s = FixedArray::make(24, 0U)
  for i = 0; i < 24; i = i + 1 {
    s[i] = w[i].to_uint()
  }
  Ranlux24::from_state(s)
}

///|
/// One step of the underlying recurrence: x(i) = x(i-24) - x(i-10) - carry.
fn ranlux24_step(g : Ranlux24) -> UInt32 {
  let j = (g.i[0] + 14) % 24
  let diff = g.s[g.i[0]].to_int64() - g.s[j].to_int64() - g.carry[0].to_int64()
  let v = if diff < 0L {
    g.carry[0] = 1U
    diff + 16777216L
  } else {
    g.carry[0] = 0U
    diff
  }
  g.s[g.i[0]] = v.to_int().reinterpret_as_uint()
  g.i[0] = j
  g.s[j]
}

///|
pub impl @contract.Rng for Ranlux24 with fn next_u32(self) -> UInt32 {
  for _k = 0; _k < 223; _k = _k + 1 {
    ignore(ranlux24_step(self))
  }
  ranlux24_step(self)
}

///|
pub impl @contract.Rng for Ranlux24 with fn next_u64(self) -> UInt64 {
  (self.next_u32().to_uint64() << 32) | self.next_u32().to_uint64()
}

///|
pub impl @contract.Seeded for Ranlux24 with fn from_seed(seed : BytesView) -> Ranlux24 {
  Ranlux24::new(seed)
}

///|
pub impl @contract.Seeded for Ranlux24 with fn seed_size() -> Int32 {
  8
}

///|
/// Ranlux48: the same generator over 48-bit words, twelve of them with a lag of
/// five, discarding 389 of every 390.
struct Ranlux48 {
  s : FixedArray[UInt64]
  i : FixedArray[Int32]
  carry : FixedArray[UInt64]
}

///|
/// A generator over the twelve state words.
pub fn Ranlux48::from_state(s : FixedArray[UInt64]) -> Ranlux48 {
  if s.length() != 12 {
    abort("Ranlux48: state is twelve words")
  }
  { s, i: [0], carry: [0], }
}

///|
/// A generator from eight bytes, seeded the way the reference does.
pub fn Ranlux48::new(seed : BytesView) -> Ranlux48 {
  Ranlux48::from_state(ranlux_fill(seed, 12, 48))
}

///|
fn ranlux48_step(g : Ranlux48) -> UInt64 {
  let j = (g.i[0] + 7) % 12
  let diff = g.s[g.i[0]] - g.s[j] - g.carry[0]
  let v = if g.s[g.i[0]] < g.s[j] + g.carry[0] {
    g.carry[0] = 1UL
    diff + 281474976710656UL
  } else {
    g.carry[0] = 0UL
    diff
  }
  g.s[g.i[0]] = v
  g.i[0] = j
  g.s[j]
}

///|
pub impl @contract.Rng for Ranlux48 with fn next_u64(self) -> UInt64 {
  for _k = 0; _k < 389; _k = _k + 1 {
    ignore(ranlux48_step(self))
  }
  ranlux48_step(self)
}

///|
pub impl @contract.Seeded for Ranlux48 with fn from_seed(seed : BytesView) -> Ranlux48 {
  Ranlux48::new(seed)
}

///|
pub impl @contract.Seeded for Ranlux48 with fn seed_size() -> Int32 {
  8
}

///|
pub extend Ranlux24 with @contract.Rng::{next_u64, next_u32, fill}

///|
pub extend Ranlux24 with @contract.Seeded::{from_seed, seed_size}

///|
pub extend Ranlux48 with @contract.Rng::{next_u64, next_u32, fill}

///|
pub extend Ranlux48 with @contract.Seeded::{from_seed, seed_size}
