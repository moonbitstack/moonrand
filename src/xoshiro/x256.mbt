///|
/// The 256-bit transition, shared by the three xoshiro256 variants.
fn step_256(s : FixedArray[UInt64]) -> Unit {
  let t = s[1] << 17
  s[2] = s[2] ^ s[0]
  s[3] = s[3] ^ s[1]
  s[1] = s[1] ^ s[2]
  s[0] = s[0] ^ s[3]
  s[2] = s[2] ^ t
  s[3] = rotl(s[3], 45)
}

///|
fn poly_256_jump() -> FixedArray[UInt64] {
  [
    0x180ec6d33cfd0abaUL, 0xd5a61266f0c9392cUL, 0xa9582618e03fc9aaUL, 0x39abdc4529b1661cUL,
  ]
}

///|
fn poly_256_long() -> FixedArray[UInt64] {
  [
    0x76e15d3efefdcbbfUL, 0xc5004e441c522fb3UL, 0x77710069854ee241UL, 0x39109bb02acbe635UL,
  ]
}

///|
/// xoshiro256\*\*: a 256-bit state and a scrambled product as the output.
struct Xoshiro256ss {
  s : FixedArray[UInt64]
}

///|
pub fn Xoshiro256ss::from_state(s : FixedArray[UInt64]) -> Xoshiro256ss {
  if s.length() != 4 {
    abort("Xoshiro256ss: state is 4 words")
  }
  { s, }
}

///|
pub fn Xoshiro256ss::new(seed : BytesView) -> Xoshiro256ss {
  Xoshiro256ss::from_state(@bits.seed_words(seed, 4))
}

///|
/// Skip 2^128 draws.
pub fn Xoshiro256ss::jump(self : Xoshiro256ss) -> Unit {
  apply_jump(self.s, poly_256_jump(), step_256)
}

///|
/// Skip 2^192 draws.
pub fn Xoshiro256ss::long_jump(self : Xoshiro256ss) -> Unit {
  apply_jump(self.s, poly_256_long(), step_256)
}

///|
pub impl @contract.Rng for Xoshiro256ss with fn next_u64(self) -> UInt64 {
  let r = rotl(self.s[1] * 5UL, 7) * 9UL
  step_256(self.s)
  r
}

///|
pub impl @contract.Seeded for Xoshiro256ss with fn from_seed(seed : BytesView) -> Xoshiro256ss {
  Xoshiro256ss::new(seed)
}

///|
pub impl @contract.Seeded for Xoshiro256ss with fn seed_size() -> Int32 {
  32
}

///|
/// xoshiro256++: a 256-bit state and a rotated sum as the output.
struct Xoshiro256pp {
  s : FixedArray[UInt64]
}

///|
pub fn Xoshiro256pp::from_state(s : FixedArray[UInt64]) -> Xoshiro256pp {
  if s.length() != 4 {
    abort("Xoshiro256pp: state is 4 words")
  }
  { s, }
}

///|
pub fn Xoshiro256pp::new(seed : BytesView) -> Xoshiro256pp {
  Xoshiro256pp::from_state(@bits.seed_words(seed, 4))
}

///|
/// Skip 2^128 draws.
pub fn Xoshiro256pp::jump(self : Xoshiro256pp) -> Unit {
  apply_jump(self.s, poly_256_jump(), step_256)
}

///|
/// Skip 2^192 draws.
pub fn Xoshiro256pp::long_jump(self : Xoshiro256pp) -> Unit {
  apply_jump(self.s, poly_256_long(), step_256)
}

///|
pub impl @contract.Rng for Xoshiro256pp with fn next_u64(self) -> UInt64 {
  let r = rotl(self.s[0] + self.s[3], 23) + self.s[0]
  step_256(self.s)
  r
}

///|
pub impl @contract.Seeded for Xoshiro256pp with fn from_seed(seed : BytesView) -> Xoshiro256pp {
  Xoshiro256pp::new(seed)
}

///|
pub impl @contract.Seeded for Xoshiro256pp with fn seed_size() -> Int32 {
  32
}

///|
/// xoshiro256+: a 256-bit state and an addition as the output.
struct Xoshiro256p {
  s : FixedArray[UInt64]
}

///|
pub fn Xoshiro256p::from_state(s : FixedArray[UInt64]) -> Xoshiro256p {
  if s.length() != 4 {
    abort("Xoshiro256p: state is 4 words")
  }
  { s, }
}

///|
pub fn Xoshiro256p::new(seed : BytesView) -> Xoshiro256p {
  Xoshiro256p::from_state(@bits.seed_words(seed, 4))
}

///|
/// Skip 2^128 draws.
pub fn Xoshiro256p::jump(self : Xoshiro256p) -> Unit {
  apply_jump(self.s, poly_256_jump(), step_256)
}

///|
/// Skip 2^192 draws.
pub fn Xoshiro256p::long_jump(self : Xoshiro256p) -> Unit {
  apply_jump(self.s, poly_256_long(), step_256)
}

///|
pub impl @contract.Rng for Xoshiro256p with fn next_u64(self) -> UInt64 {
  let r = self.s[0] + self.s[3]
  step_256(self.s)
  r
}

///|
pub impl @contract.Seeded for Xoshiro256p with fn from_seed(seed : BytesView) -> Xoshiro256p {
  Xoshiro256p::new(seed)
}

///|
pub impl @contract.Seeded for Xoshiro256p with fn seed_size() -> Int32 {
  32
}

///|
pub extend Xoshiro256ss with @contract.Rng::{next_u64, next_u32, fill}

///|
pub extend Xoshiro256ss with @contract.Seeded::{from_seed, seed_size}

///|
pub extend Xoshiro256pp with @contract.Rng::{next_u64, next_u32, fill}

///|
pub extend Xoshiro256pp with @contract.Seeded::{from_seed, seed_size}

///|
pub extend Xoshiro256p with @contract.Rng::{next_u64, next_u32, fill}

///|
pub extend Xoshiro256p with @contract.Seeded::{from_seed, seed_size}
