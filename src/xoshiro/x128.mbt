///|
/// 32-bit `xoroshiro64*` / `xoroshiro64**` and 64-bit `xoroshiro128+` / `++` / `**`.
fn step_xoro64(s : FixedArray[UInt32]) -> Unit {
  let s0 = s[0]
  let s1 = s[1] ^ s0
  s[0] = rotl32(s0, 26) ^ s1 ^ (s1 << 9)
  s[1] = rotl32(s1, 13)
}

///|
fn step_xoro_24(s : FixedArray[UInt64]) -> Unit {
  let s0 = s[0]
  let s1 = s[1] ^ s0
  s[0] = rotl(s0, 24) ^ s1 ^ (s1 << 16)
  s[1] = rotl(s1, 37)
}

///|
fn step_xoro_49(s : FixedArray[UInt64]) -> Unit {
  let s0 = s[0]
  let s1 = s[1] ^ s0
  s[0] = rotl(s0, 49) ^ s1 ^ (s1 << 21)
  s[1] = rotl(s1, 28)
}

///|
fn poly_xoro_jump() -> FixedArray[UInt64] {
  [0xdf900294d8f554a5UL, 0x170865df4b3201fcUL]
}

///|
fn poly_xoro_long() -> FixedArray[UInt64] {
  [0xd2a98b26625eee7bUL, 0xdddf9b1090aa7ac1UL]
}

///|
fn poly_xoro_pp_jump() -> FixedArray[UInt64] {
  [0x2bd7a6a6e99c2ddcUL, 0x0992ccaf6a6fca05UL]
}

///|
fn poly_xoro_pp_long() -> FixedArray[UInt64] {
  [0x360fd5f2cf8d5d99UL, 0x9c6e6877736c46e3UL]
}

///|
/// xoroshiro64*: 64-bit state producing 32-bit words via a single multiply.
struct Xoroshiro64s {
  s : FixedArray[UInt32]
}

///|
pub fn Xoroshiro64s::from_state(s : FixedArray[UInt32]) -> Xoroshiro64s {
  if s.length() != 2 {
    abort("Xoroshiro64s: state is 2 words")
  }
  { s, }
}

///|
pub fn Xoroshiro64s::new(seed : BytesView) -> Xoroshiro64s {
  let w = @bits.seed_words(seed, 1)[0]
  let s0 = w.to_uint()
  let s1 = (w >> 32).to_uint()
  Xoroshiro64s::from_state([if s0 == 0U && s1 == 0U { 1U } else { s0 }, s1])
}

///|
pub impl @contract.Rng for Xoroshiro64s with fn next_u32(self) -> UInt32 {
  let r = self.s[0] * 0x9E3779BBU
  step_xoro64(self.s)
  r
}

///|
pub impl @contract.Rng for Xoroshiro64s with fn next_u64(self) -> UInt64 {
  let hi = self.next_u32().to_uint64()
  let lo = self.next_u32().to_uint64()
  (hi << 32) | lo
}

///|
pub impl @contract.Seeded for Xoroshiro64s with fn from_seed(seed : BytesView) -> Xoroshiro64s {
  Xoroshiro64s::new(seed)
}

///|
pub impl @contract.Seeded for Xoroshiro64s with fn seed_size() -> Int32 {
  8
}

///|
/// xoroshiro64**: 64-bit state producing 32-bit words via a scrambled product.
struct Xoroshiro64ss {
  s : FixedArray[UInt32]
}

///|
pub fn Xoroshiro64ss::from_state(s : FixedArray[UInt32]) -> Xoroshiro64ss {
  if s.length() != 2 {
    abort("Xoroshiro64ss: state is 2 words")
  }
  { s, }
}

///|
pub fn Xoroshiro64ss::new(seed : BytesView) -> Xoroshiro64ss {
  let w = @bits.seed_words(seed, 1)[0]
  let s0 = w.to_uint()
  let s1 = (w >> 32).to_uint()
  Xoroshiro64ss::from_state([if s0 == 0U && s1 == 0U { 1U } else { s0 }, s1])
}

///|
pub impl @contract.Rng for Xoroshiro64ss with fn next_u32(self) -> UInt32 {
  let r = rotl32(self.s[0] * 0x9E3779BBU, 5) * 5U
  step_xoro64(self.s)
  r
}

///|
pub impl @contract.Rng for Xoroshiro64ss with fn next_u64(self) -> UInt64 {
  let hi = self.next_u32().to_uint64()
  let lo = self.next_u32().to_uint64()
  (hi << 32) | lo
}

///|
pub impl @contract.Seeded for Xoroshiro64ss with fn from_seed(seed : BytesView) -> Xoroshiro64ss {
  Xoroshiro64ss::new(seed)
}

///|
pub impl @contract.Seeded for Xoroshiro64ss with fn seed_size() -> Int32 {
  8
}

///|
/// xoroshiro128+: two words of state, an addition as the output.
struct Xoroshiro128p {
  s : FixedArray[UInt64]
}

///|
pub fn Xoroshiro128p::from_state(s : FixedArray[UInt64]) -> Xoroshiro128p {
  if s.length() != 2 {
    abort("Xoroshiro128p: state is 2 words")
  }
  { s, }
}

///|
pub fn Xoroshiro128p::new(seed : BytesView) -> Xoroshiro128p {
  Xoroshiro128p::from_state(@bits.seed_words(seed, 2))
}

///|
pub fn Xoroshiro128p::jump(self : Xoroshiro128p) -> Unit {
  apply_jump(self.s, poly_xoro_jump(), step_xoro_24)
}

///|
pub fn Xoroshiro128p::long_jump(self : Xoroshiro128p) -> Unit {
  apply_jump(self.s, poly_xoro_long(), step_xoro_24)
}

///|
pub impl @contract.Rng for Xoroshiro128p with fn next_u64(self) -> UInt64 {
  let r = self.s[0] + self.s[1]
  step_xoro_24(self.s)
  r
}

///|
pub impl @contract.Seeded for Xoroshiro128p with fn from_seed(seed : BytesView) -> Xoroshiro128p {
  Xoroshiro128p::new(seed)
}

///|
pub impl @contract.Seeded for Xoroshiro128p with fn seed_size() -> Int32 {
  16
}

///|
/// xoroshiro128++: two words of state, a rotated sum as the output.
struct Xoroshiro128pp {
  s : FixedArray[UInt64]
}

///|
pub fn Xoroshiro128pp::from_state(s : FixedArray[UInt64]) -> Xoroshiro128pp {
  if s.length() != 2 {
    abort("Xoroshiro128pp: state is 2 words")
  }
  { s, }
}

///|
pub fn Xoroshiro128pp::new(seed : BytesView) -> Xoroshiro128pp {
  Xoroshiro128pp::from_state(@bits.seed_words(seed, 2))
}

///|
pub fn Xoroshiro128pp::jump(self : Xoroshiro128pp) -> Unit {
  apply_jump(self.s, poly_xoro_pp_jump(), step_xoro_49)
}

///|
pub fn Xoroshiro128pp::long_jump(self : Xoroshiro128pp) -> Unit {
  apply_jump(self.s, poly_xoro_pp_long(), step_xoro_49)
}

///|
pub impl @contract.Rng for Xoroshiro128pp with fn next_u64(self) -> UInt64 {
  let r = rotl(self.s[0] + self.s[1], 17) + self.s[0]
  step_xoro_49(self.s)
  r
}

///|
pub impl @contract.Seeded for Xoroshiro128pp with fn from_seed(seed : BytesView) -> Xoroshiro128pp {
  Xoroshiro128pp::new(seed)
}

///|
pub impl @contract.Seeded for Xoroshiro128pp with fn seed_size() -> Int32 {
  16
}

///|
/// xoroshiro128\*\*: two words of state, a scrambled product as the output.
struct Xoroshiro128ss {
  s : FixedArray[UInt64]
}

///|
pub fn Xoroshiro128ss::from_state(s : FixedArray[UInt64]) -> Xoroshiro128ss {
  if s.length() != 2 {
    abort("Xoroshiro128ss: state is 2 words")
  }
  { s, }
}

///|
pub fn Xoroshiro128ss::new(seed : BytesView) -> Xoroshiro128ss {
  Xoroshiro128ss::from_state(@bits.seed_words(seed, 2))
}

///|
pub fn Xoroshiro128ss::jump(self : Xoroshiro128ss) -> Unit {
  apply_jump(self.s, poly_xoro_jump(), step_xoro_24)
}

///|
pub fn Xoroshiro128ss::long_jump(self : Xoroshiro128ss) -> Unit {
  apply_jump(self.s, poly_xoro_long(), step_xoro_24)
}

///|
pub impl @contract.Rng for Xoroshiro128ss with fn next_u64(self) -> UInt64 {
  let r = rotl(self.s[0] * 5UL, 7) * 9UL
  step_xoro_24(self.s)
  r
}

///|
pub impl @contract.Seeded for Xoroshiro128ss with fn from_seed(seed : BytesView) -> Xoroshiro128ss {
  Xoroshiro128ss::new(seed)
}

///|
pub impl @contract.Seeded for Xoroshiro128ss with fn seed_size() -> Int32 {
  16
}

///|
pub extend Xoroshiro64s with @contract.Rng::{next_u64, next_u32, fill}

///|
pub extend Xoroshiro64s with @contract.Seeded::{from_seed, seed_size}

///|
pub extend Xoroshiro64ss with @contract.Rng::{next_u64, next_u32, fill}

///|
pub extend Xoroshiro64ss with @contract.Seeded::{from_seed, seed_size}

///|
pub extend Xoroshiro128p with @contract.Rng::{next_u64, next_u32, fill}

///|
pub extend Xoroshiro128p with @contract.Seeded::{from_seed, seed_size}

///|
pub extend Xoroshiro128pp with @contract.Rng::{next_u64, next_u32, fill}

///|
pub extend Xoroshiro128pp with @contract.Seeded::{from_seed, seed_size}

///|
pub extend Xoroshiro128ss with @contract.Rng::{next_u64, next_u32, fill}

///|
pub extend Xoroshiro128ss with @contract.Seeded::{from_seed, seed_size}
