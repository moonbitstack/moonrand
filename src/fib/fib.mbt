///|
/// Lagged Fibonacci generators and the carry forms of them. They are cheap and
/// they pass the tests, but they are linear over the words they add, which is
/// why the ranlux variants throw most of their output away.

///|
/// AdditiveCongruential: x(n) = x(n-55) + x(n-24) modulo 2^32, the lagged
/// Fibonacci generator of the numerical recipes.
struct AdditiveCongruential {
  s : FixedArray[UInt32]
  i : FixedArray[Int32]
}

///|
/// A generator over the 55 state words.
pub fn AdditiveCongruential::from_state(
  s : FixedArray[UInt32],
) -> AdditiveCongruential {
  if s.length() != 55 {
    abort("AdditiveCongruential: state is 55 words")
  }
  { s, i: [0], }
}

///|
/// A generator from 55 words of SplitMix64 output, none of them all zero.
pub fn AdditiveCongruential::new(seed : BytesView) -> AdditiveCongruential {
  let w = @bits.seed_words(seed, 28)
  let s = FixedArray::make(55, 0U)
  let mut any = false
  for i = 0; i < 27; i = i + 1 {
    s[i * 2] = w[i].to_uint()
    s[i * 2 + 1] = (w[i] >> 32).to_uint()
  }
  for i = 0; i < 55; i = i + 1 {
    any = any || s[i] != 0U
  }
  if !any {
    s[0] = 1U
  }
  AdditiveCongruential::from_state(s)
}

///|
pub impl @contract.Rng for AdditiveCongruential with fn next_u32(self) -> UInt32 {
  let j = (self.i[0] + 31) % 55
  let v = self.s[self.i[0]] + self.s[j]
  self.s[self.i[0]] = v
  self.i[0] = j
  v
}

///|
pub impl @contract.Rng for AdditiveCongruential with fn next_u64(self) -> UInt64 {
  (self.next_u32().to_uint64() << 32) | self.next_u32().to_uint64()
}

///|
pub impl @contract.Seeded for AdditiveCongruential with fn from_seed(
  seed : BytesView,
) -> AdditiveCongruential {
  AdditiveCongruential::new(seed)
}

///|
pub impl @contract.Seeded for AdditiveCongruential with fn seed_size() -> Int32 {
  220
}

///|
/// LaggedFibonacci: the same recurrence with lags 607 and 273, for a period
/// that does not fit in a demo.
struct LaggedFibonacci {
  s : FixedArray[UInt32]
  i : FixedArray[Int32]
}

///|
/// A generator over the 607 state words.
pub fn LaggedFibonacci::from_state(s : FixedArray[UInt32]) -> LaggedFibonacci {
  if s.length() != 607 {
    abort("LaggedFibonacci: state is 607 words")
  }
  { s, i: [0], }
}

///|
/// A generator from 607 words of SplitMix64 output.
pub fn LaggedFibonacci::new(seed : BytesView) -> LaggedFibonacci {
  let w = @bits.seed_words(seed, 304)
  let s = FixedArray::make(607, 0U)
  let mut any = false
  for i = 0; i < 303; i = i + 1 {
    s[i * 2] = w[i].to_uint()
    s[i * 2 + 1] = (w[i] >> 32).to_uint()
  }
  s[606] = w[303].to_uint()
  for i = 0; i < 607; i = i + 1 {
    any = any || s[i] != 0U
  }
  if !any {
    s[0] = 1U
  }
  LaggedFibonacci::from_state(s)
}

///|
pub impl @contract.Rng for LaggedFibonacci with fn next_u32(self) -> UInt32 {
  let j = (self.i[0] + 334) % 607
  let v = self.s[self.i[0]] + self.s[j]
  self.s[self.i[0]] = v
  self.i[0] = j
  v
}

///|
pub impl @contract.Rng for LaggedFibonacci with fn next_u64(self) -> UInt64 {
  (self.next_u32().to_uint64() << 32) | self.next_u32().to_uint64()
}

///|
pub impl @contract.Seeded for LaggedFibonacci with fn from_seed(
  seed : BytesView,
) -> LaggedFibonacci {
  LaggedFibonacci::new(seed)
}

///|
pub impl @contract.Seeded for LaggedFibonacci with fn seed_size() -> Int32 {
  2428
}

///|
/// AddWithCarry: Marsaglia's add-with-carry over 55 words, the carry kept
/// across draws so that the recurrence is not linear modulo 2^32.
struct AddWithCarry {
  s : FixedArray[UInt32]
  i : FixedArray[Int32]
  carry : FixedArray[UInt32]
}

///|
/// A generator over the 55 state words, with the carry clear.
pub fn AddWithCarry::from_state(s : FixedArray[UInt32]) -> AddWithCarry {
  if s.length() != 55 {
    abort("AddWithCarry: state is 55 words")
  }
  { s, i: [0], carry: [0], }
}

///|
/// A generator from 55 words of SplitMix64 output.
pub fn AddWithCarry::new(seed : BytesView) -> AddWithCarry {
  let base = AdditiveCongruential::new(seed)
  let s = FixedArray::make(55, 0U)
  for i = 0; i < 55; i = i + 1 {
    s[i] = base.s[i]
  }
  AddWithCarry::from_state(s)
}

///|
pub impl @contract.Rng for AddWithCarry with fn next_u32(self) -> UInt32 {
  let j = (self.i[0] + 31) % 55
  let sum = self.s[self.i[0]].to_uint64() +
    self.s[j].to_uint64() +
    self.carry[0].to_uint64()
  self.s[self.i[0]] = (sum & 0xFFFFFFFFUL).to_uint()
  self.carry[0] = (sum >> 32).to_uint()
  let v = self.s[self.i[0]]
  self.i[0] = j
  v
}

///|
pub impl @contract.Rng for AddWithCarry with fn next_u64(self) -> UInt64 {
  (self.next_u32().to_uint64() << 32) | self.next_u32().to_uint64()
}

///|
pub impl @contract.Seeded for AddWithCarry with fn from_seed(seed : BytesView) -> AddWithCarry {
  AddWithCarry::new(seed)
}

///|
pub impl @contract.Seeded for AddWithCarry with fn seed_size() -> Int32 {
  220
}

///|
/// SubtractWithBorrow: the same shape with a borrow, over 55 words. The borrow
/// is what makes the state more than the sum of its words.
struct SubtractWithBorrow {
  s : FixedArray[UInt32]
  i : FixedArray[Int32]
  borrow : FixedArray[UInt32]
}

///|
/// A generator over the 55 state words, with the borrow clear.
pub fn SubtractWithBorrow::from_state(
  s : FixedArray[UInt32],
) -> SubtractWithBorrow {
  if s.length() != 55 {
    abort("SubtractWithBorrow: state is 55 words")
  }
  { s, i: [0], borrow: [0], }
}

///|
/// A generator from 55 words of SplitMix64 output.
pub fn SubtractWithBorrow::new(seed : BytesView) -> SubtractWithBorrow {
  let base = AdditiveCongruential::new(seed)
  let s = FixedArray::make(55, 0U)
  for i = 0; i < 55; i = i + 1 {
    s[i] = base.s[i]
  }
  SubtractWithBorrow::from_state(s)
}

///|
pub impl @contract.Rng for SubtractWithBorrow with fn next_u32(self) -> UInt32 {
  let j = (self.i[0] + 31) % 55
  let diff = self.s[self.i[0]].to_int64() -
    self.s[j].to_int64() -
    self.borrow[0].to_int64()
  if diff < 0L {
    self.s[self.i[0]] = (diff + 4294967296L).to_int().reinterpret_as_uint()
    self.borrow[0] = 1U
  } else {
    self.s[self.i[0]] = diff.to_int().reinterpret_as_uint()
    self.borrow[0] = 0U
  }
  let v = self.s[self.i[0]]
  self.i[0] = j
  v
}

///|
pub impl @contract.Rng for SubtractWithBorrow with fn next_u64(self) -> UInt64 {
  (self.next_u32().to_uint64() << 32) | self.next_u32().to_uint64()
}

///|
pub impl @contract.Seeded for SubtractWithBorrow with fn from_seed(
  seed : BytesView,
) -> SubtractWithBorrow {
  SubtractWithBorrow::new(seed)
}

///|
pub impl @contract.Seeded for SubtractWithBorrow with fn seed_size() -> Int32 {
  220
}

///|
pub extend AdditiveCongruential with @contract.Rng::{next_u64, next_u32, fill}

///|
pub extend AdditiveCongruential with @contract.Seeded::{from_seed, seed_size}

///|
pub extend LaggedFibonacci with @contract.Rng::{next_u64, next_u32, fill}

///|
pub extend LaggedFibonacci with @contract.Seeded::{from_seed, seed_size}

///|
pub extend AddWithCarry with @contract.Rng::{next_u64, next_u32, fill}

///|
pub extend AddWithCarry with @contract.Seeded::{from_seed, seed_size}

///|
pub extend SubtractWithBorrow with @contract.Rng::{next_u64, next_u32, fill}

///|
pub extend SubtractWithBorrow with @contract.Seeded::{from_seed, seed_size}
