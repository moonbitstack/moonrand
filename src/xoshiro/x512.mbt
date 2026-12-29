///|
/// The 512-bit transition, shared by the three xoshiro512 variants.
fn step_512(s : FixedArray[UInt64]) -> Unit {
  let t = s[1] << 11
  s[2] = s[2] ^ s[0]
  s[5] = s[5] ^ s[1]
  s[1] = s[1] ^ s[2]
  s[7] = s[7] ^ s[3]
  s[3] = s[3] ^ s[4]
  s[4] = s[4] ^ s[5]
  s[0] = s[0] ^ s[6]
  s[6] = s[6] ^ s[7]
  s[6] = s[6] ^ t
  s[7] = rotl(s[7], 21)
}

///|
fn poly_512_jump() -> FixedArray[UInt64] {
  [
    0x33ed89b6e7a353f9UL, 0x760083d7955323beUL, 0x2837f2fbb5f22faeUL, 0x4b8c5674d309511cUL,
    0xb11ac47a7ba28c25UL, 0xf1be7667092bcc1cUL, 0x53851efdb6df0aafUL, 0x1ebbc8b23eaf25dbUL,
  ]
}

///|
fn poly_512_long() -> FixedArray[UInt64] {
  [
    0x11467fef8f921d28UL, 0xa2a819f2e79c8ea8UL, 0xa8299fc284b3959aUL, 0xb4d347340ca63ee1UL,
    0x1cb0940bedbff6ceUL, 0xd956c5c4fa1f8e17UL, 0x915e38fd4eda93bcUL, 0x5b3ccdfa5d7daca5UL,
  ]
}

///|
/// xoshiro512\*\*: a 512-bit state and a scrambled product as the output.
struct Xoshiro512ss {
  s : FixedArray[UInt64]
}

///|
pub fn Xoshiro512ss::from_state(s : FixedArray[UInt64]) -> Xoshiro512ss {
  if s.length() != 8 {
    abort("Xoshiro512ss: state is 8 words")
  }
  { s, }
}

///|
pub fn Xoshiro512ss::new(seed : BytesView) -> Xoshiro512ss {
  Xoshiro512ss::from_state(@bits.seed_words(seed, 8))
}

///|
/// Skip 2^256 draws.
pub fn Xoshiro512ss::jump(self : Xoshiro512ss) -> Unit {
  apply_jump(self.s, poly_512_jump(), step_512)
}

///|
/// Skip 2^384 draws.
pub fn Xoshiro512ss::long_jump(self : Xoshiro512ss) -> Unit {
  apply_jump(self.s, poly_512_long(), step_512)
}

///|
pub impl @contract.Rng for Xoshiro512ss with fn next_u64(self) -> UInt64 {
  let r = rotl(self.s[1] * 5UL, 7) * 9UL
  step_512(self.s)
  r
}

///|
pub impl @contract.Seeded for Xoshiro512ss with fn from_seed(seed : BytesView) -> Xoshiro512ss {
  Xoshiro512ss::new(seed)
}

///|
pub impl @contract.Seeded for Xoshiro512ss with fn seed_size() -> Int32 {
  64
}

///|
/// xoshiro512++: a 512-bit state and a rotated sum as the output.
struct Xoshiro512pp {
  s : FixedArray[UInt64]
}

///|
pub fn Xoshiro512pp::from_state(s : FixedArray[UInt64]) -> Xoshiro512pp {
  if s.length() != 8 {
    abort("Xoshiro512pp: state is 8 words")
  }
  { s, }
}

///|
pub fn Xoshiro512pp::new(seed : BytesView) -> Xoshiro512pp {
  Xoshiro512pp::from_state(@bits.seed_words(seed, 8))
}

///|
/// Skip 2^256 draws.
pub fn Xoshiro512pp::jump(self : Xoshiro512pp) -> Unit {
  apply_jump(self.s, poly_512_jump(), step_512)
}

///|
/// Skip 2^384 draws.
pub fn Xoshiro512pp::long_jump(self : Xoshiro512pp) -> Unit {
  apply_jump(self.s, poly_512_long(), step_512)
}

///|
pub impl @contract.Rng for Xoshiro512pp with fn next_u64(self) -> UInt64 {
  let r = rotl(self.s[0] + self.s[2], 17) + self.s[2]
  step_512(self.s)
  r
}

///|
pub impl @contract.Seeded for Xoshiro512pp with fn from_seed(seed : BytesView) -> Xoshiro512pp {
  Xoshiro512pp::new(seed)
}

///|
pub impl @contract.Seeded for Xoshiro512pp with fn seed_size() -> Int32 {
  64
}

///|
/// xoshiro512+: a 512-bit state and an addition as the output.
struct Xoshiro512p {
  s : FixedArray[UInt64]
}

///|
pub fn Xoshiro512p::from_state(s : FixedArray[UInt64]) -> Xoshiro512p {
  if s.length() != 8 {
    abort("Xoshiro512p: state is 8 words")
  }
  { s, }
}

///|
pub fn Xoshiro512p::new(seed : BytesView) -> Xoshiro512p {
  Xoshiro512p::from_state(@bits.seed_words(seed, 8))
}

///|
/// Skip 2^256 draws.
pub fn Xoshiro512p::jump(self : Xoshiro512p) -> Unit {
  apply_jump(self.s, poly_512_jump(), step_512)
}

///|
/// Skip 2^384 draws.
pub fn Xoshiro512p::long_jump(self : Xoshiro512p) -> Unit {
  apply_jump(self.s, poly_512_long(), step_512)
}

///|
pub impl @contract.Rng for Xoshiro512p with fn next_u64(self) -> UInt64 {
  let r = self.s[0] + self.s[2]
  step_512(self.s)
  r
}

///|
pub impl @contract.Seeded for Xoshiro512p with fn from_seed(seed : BytesView) -> Xoshiro512p {
  Xoshiro512p::new(seed)
}

///|
pub impl @contract.Seeded for Xoshiro512p with fn seed_size() -> Int32 {
  64
}

///|
pub extend Xoshiro512ss with @contract.Rng::{next_u64, next_u32, fill}

///|
pub extend Xoshiro512ss with @contract.Seeded::{from_seed, seed_size}

///|
pub extend Xoshiro512pp with @contract.Rng::{next_u64, next_u32, fill}

///|
pub extend Xoshiro512pp with @contract.Seeded::{from_seed, seed_size}

///|
pub extend Xoshiro512p with @contract.Rng::{next_u64, next_u32, fill}

///|
pub extend Xoshiro512p with @contract.Seeded::{from_seed, seed_size}
