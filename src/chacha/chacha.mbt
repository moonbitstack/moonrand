///|
/// ChaCha: a 256-bit-key stream cipher, used here as a generator. The three
/// variants differ only in round count; the 12-round form is the library
/// default. The cipher follows RFC 8439 exactly (32-bit block counter in
/// state word 12, 96-bit nonce in words 13-15); `gen_vectors` checks its
/// keystream against the RFC test vectors.
///
/// State lives in interior-mutable `Array` buffers and `mut` scalars, so
/// `next_u64` advances the generator through a by-value `Self`.
struct ChaCha8 {
  key : Array[UInt32]
  mut nonce0 : UInt32
  mut nonce1 : UInt32
  nonce2 : UInt32
  mut ctr : UInt32
  words : Array[UInt32]
  mut pos : Int32
}

///|
/// Twelve rounds of ChaCha: the default generator, `StdRng`.
struct ChaCha12 {
  key : Array[UInt32]
  mut nonce0 : UInt32
  mut nonce1 : UInt32
  nonce2 : UInt32
  mut ctr : UInt32
  words : Array[UInt32]
  mut pos : Int32
}

///|
/// Twenty rounds of ChaCha, the count RFC 8439 specifies.
struct ChaCha20 {
  key : Array[UInt32]
  mut nonce0 : UInt32
  mut nonce1 : UInt32
  nonce2 : UInt32
  mut ctr : UInt32
  words : Array[UInt32]
  mut pos : Int32
}

///|
/// Start from a seed, a 96-bit nonce in three words, and a block counter: one
/// key can feed several streams that never meet.
pub fn ChaCha8::with_nonce(
  seed : BytesView,
  nonce0 : UInt32,
  nonce1 : UInt32,
  nonce2 : UInt32,
  ctr : UInt32,
) -> ChaCha8 {
  let (key, words) = new_chacha(seed)
  { key, nonce0, nonce1, nonce2, ctr, words, pos: 16, }
}

///|
pub fn ChaCha8::new(seed : BytesView) -> ChaCha8 {
  ChaCha8::with_nonce(seed, 0U, 0U, 0U, 0U)
}

///|
/// Start from a seed, a 96-bit nonce in three words, and a block counter: one
/// key can feed several streams that never meet.
pub fn ChaCha12::with_nonce(
  seed : BytesView,
  nonce0 : UInt32,
  nonce1 : UInt32,
  nonce2 : UInt32,
  ctr : UInt32,
) -> ChaCha12 {
  let (key, words) = new_chacha(seed)
  { key, nonce0, nonce1, nonce2, ctr, words, pos: 16, }
}

///|
pub fn ChaCha12::new(seed : BytesView) -> ChaCha12 {
  ChaCha12::with_nonce(seed, 0U, 0U, 0U, 0U)
}

///|
/// Start from a seed, a 96-bit nonce in three words, and a block counter: one
/// key can feed several streams that never meet.
pub fn ChaCha20::with_nonce(
  seed : BytesView,
  nonce0 : UInt32,
  nonce1 : UInt32,
  nonce2 : UInt32,
  ctr : UInt32,
) -> ChaCha20 {
  let (key, words) = new_chacha(seed)
  { key, nonce0, nonce1, nonce2, ctr, words, pos: 16, }
}

///|
pub fn ChaCha20::new(seed : BytesView) -> ChaCha20 {
  ChaCha20::with_nonce(seed, 0U, 0U, 0U, 0U)
}

///|
/// Replace key material in place, wipe the buffered block, and reset the
/// block counter to zero.
pub fn ChaCha8::reseed(self : ChaCha8, seed : BytesView) -> Unit {
  reseed_into(self.key, self.words, seed)
  self.ctr = 0U
  self.pos = 16
}

///|
/// Replace key material in place, wipe the buffered block, and reset the
/// block counter to zero.
pub fn ChaCha12::reseed(self : ChaCha12, seed : BytesView) -> Unit {
  reseed_into(self.key, self.words, seed)
  self.ctr = 0U
  self.pos = 16
}

///|
/// Replace key material in place, wipe the buffered block, and reset the
/// block counter to zero.
pub fn ChaCha20::reseed(self : ChaCha20, seed : BytesView) -> Unit {
  reseed_into(self.key, self.words, seed)
  self.ctr = 0U
  self.pos = 16
}

///|
/// Select an independent 64-bit stream ID stored in nonce words 0 and 1,
/// invalidating any buffered keystream block.
pub fn ChaCha8::set_stream(self : ChaCha8, stream : UInt64) -> Unit {
  self.nonce0 = stream.to_uint()
  self.nonce1 = (stream >> 32).to_uint()
  self.ctr = 0U
  self.pos = 16
}

///|
/// Select an independent 64-bit stream ID stored in nonce words 0 and 1.
pub fn ChaCha12::set_stream(self : ChaCha12, stream : UInt64) -> Unit {
  self.nonce0 = stream.to_uint()
  self.nonce1 = (stream >> 32).to_uint()
  self.ctr = 0U
  self.pos = 16
}

///|
/// Select an independent 64-bit stream ID stored in nonce words 0 and 1.
pub fn ChaCha20::set_stream(self : ChaCha20, stream : UInt64) -> Unit {
  self.nonce0 = stream.to_uint()
  self.nonce1 = (stream >> 32).to_uint()
  self.ctr = 0U
  self.pos = 16
}

///|
/// Current 64-bit stream ID from nonce words 0 and 1.
pub fn ChaCha8::stream_id(self : ChaCha8) -> UInt64 {
  self.nonce0.to_uint64() | (self.nonce1.to_uint64() << 32)
}

///|
/// Current 64-bit stream ID from nonce words 0 and 1.
pub fn ChaCha12::stream_id(self : ChaCha12) -> UInt64 {
  self.nonce0.to_uint64() | (self.nonce1.to_uint64() << 32)
}

///|
/// Current 64-bit stream ID from nonce words 0 and 1.
pub fn ChaCha20::stream_id(self : ChaCha20) -> UInt64 {
  self.nonce0.to_uint64() | (self.nonce1.to_uint64() << 32)
}

///|
/// Current offset in 32-bit keystream words since block counter zero.
pub fn ChaCha8::word_pos(self : ChaCha8) -> UInt64 {
  chacha_word_pos(self.ctr, self.pos)
}

///|
/// Current offset in 32-bit keystream words since block counter zero.
pub fn ChaCha12::word_pos(self : ChaCha12) -> UInt64 {
  chacha_word_pos(self.ctr, self.pos)
}

///|
/// Current offset in 32-bit keystream words since block counter zero.
pub fn ChaCha20::word_pos(self : ChaCha20) -> UInt64 {
  chacha_word_pos(self.ctr, self.pos)
}

///|
pub impl @contract.Rng for ChaCha8 with fn next_u64(self) -> UInt64 {
  let (v, c, p) = chacha_next_u64(
    self.key,
    self.nonce0,
    self.nonce1,
    self.nonce2,
    self.ctr,
    self.words,
    self.pos,
    8,
  )
  self.ctr = c
  self.pos = p
  v
}

///|
pub impl @contract.Rng for ChaCha12 with fn next_u64(self) -> UInt64 {
  let (v, c, p) = chacha_next_u64(
    self.key,
    self.nonce0,
    self.nonce1,
    self.nonce2,
    self.ctr,
    self.words,
    self.pos,
    12,
  )
  self.ctr = c
  self.pos = p
  v
}

///|
pub impl @contract.Rng for ChaCha20 with fn next_u64(self) -> UInt64 {
  let (v, c, p) = chacha_next_u64(
    self.key,
    self.nonce0,
    self.nonce1,
    self.nonce2,
    self.ctr,
    self.words,
    self.pos,
    20,
  )
  self.ctr = c
  self.pos = p
  v
}

///|
/// Skip the next `n` 64-bit draws in O(1) via the block counter.
pub fn ChaCha8::advance(self : ChaCha8, n : UInt64) -> Unit {
  let (ctr, pos) = chacha_advance(
    self.key,
    self.nonce0,
    self.nonce1,
    self.nonce2,
    self.words,
    self.ctr,
    self.pos,
    8,
    n,
  )
  self.ctr = ctr
  self.pos = pos
}

///|
/// Skip the next `n` 64-bit draws.
pub fn ChaCha12::advance(self : ChaCha12, n : UInt64) -> Unit {
  let (ctr, pos) = chacha_advance(
    self.key,
    self.nonce0,
    self.nonce1,
    self.nonce2,
    self.words,
    self.ctr,
    self.pos,
    12,
    n,
  )
  self.ctr = ctr
  self.pos = pos
}

///|
/// Skip the next `n` 64-bit draws.
pub fn ChaCha20::advance(self : ChaCha20, n : UInt64) -> Unit {
  let (ctr, pos) = chacha_advance(
    self.key,
    self.nonce0,
    self.nonce1,
    self.nonce2,
    self.words,
    self.ctr,
    self.pos,
    20,
    n,
  )
  self.ctr = ctr
  self.pos = pos
}

///|
pub impl @contract.Secure for ChaCha8

///|
pub impl @contract.Secure for ChaCha12

///|
pub impl @contract.Secure for ChaCha20

///|
pub impl @contract.Seeded for ChaCha8 with fn from_seed(seed : BytesView) -> ChaCha8 {
  ChaCha8::new(seed)
}

///|
pub impl @contract.Seeded for ChaCha8 with fn seed_size() -> Int32 {
  32
}

///|
pub impl @contract.Seeded for ChaCha12 with fn from_seed(seed : BytesView) -> ChaCha12 {
  ChaCha12::new(seed)
}

///|
pub impl @contract.Seeded for ChaCha12 with fn seed_size() -> Int32 {
  32
}

///|
pub impl @contract.Seeded for ChaCha20 with fn from_seed(seed : BytesView) -> ChaCha20 {
  ChaCha20::new(seed)
}

///|
pub impl @contract.Seeded for ChaCha20 with fn seed_size() -> Int32 {
  32
}

///|
pub extend ChaCha8 with @contract.Rng::{next_u64, next_u32, fill}

///|
pub extend ChaCha12 with @contract.Rng::{next_u64, next_u32, fill}

///|
pub extend ChaCha20 with @contract.Rng::{next_u64, next_u32, fill}

///|
pub extend ChaCha8 with @contract.Seeded::{from_seed, seed_size}

///|
pub extend ChaCha12 with @contract.Seeded::{from_seed, seed_size}

///|
pub extend ChaCha20 with @contract.Seeded::{from_seed, seed_size}
