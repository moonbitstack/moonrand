///|
/// Black-Rogaway cycle-walking generalized Feistel format-preserving random
/// permutation over `[0, n)` in O(1) memory and O(rounds) time per lookup.
/// No O(N) index array is ever allocated, supporting billions of indices.
pub struct Permuter {
  n : Int64
  a : Int64
  b : Int64
  seed : UInt64
  rounds : Int32
}

///|
fn isqrt_ceil(n : Int64) -> Int64 {
  if n <= 1L {
    return 1L
  }
  let mut r = n.to_double().sqrt().to_int64()
  while r * r < n {
    r = r + 1L
  }
  while (r - 1L) * (r - 1L) >= n {
    r = r - 1L
  }
  r
}

///|
/// Construct a bijective O(1)-memory random permutation on `[0, n)`.
pub fn Permuter::new(n~ : Int64, seed~ : UInt64, rounds? : Int32) -> Permuter {
  if n <= 0L {
    abort("Permuter::new: n must be positive")
  }
  let rds = match rounds {
    Some(r) => if r < 2 { 2 } else { r }
    None => 4
  }
  let a = isqrt_ceil(n)
  let b = (n + a - 1L) / a
  { n, a, b, seed, rounds: rds, }
}

///|
/// Domain size `n`.
pub fn Permuter::len(self : Permuter) -> Int64 {
  self.n
}

///|
fn feistel_round(seed : UInt64, round : Int32, val : Int64) -> UInt64 {
  let k = seed ^ (round.to_uint64() * 0x9E3779B97F4A7C15UL)
  @bits.mix64(k ^ val.reinterpret_as_uint64())
}

///|
fn pos_mod(x : Int64, m : Int64) -> Int64 {
  let r = x % m
  if r < 0L {
    r + m
  } else {
    r
  }
}

///|
fn feistel_enc(self : Permuter, m : Int64) -> Int64 {
  let mut l = m % self.a
  let mut r = m / self.a
  for j = 0; j < self.rounds; j = j + 1 {
    let f = feistel_round(self.seed, j, r)
    if j % 2 == 0 {
      let next = (
          l.reinterpret_as_uint64() + f % self.a.reinterpret_as_uint64()
        ) %
        self.a.reinterpret_as_uint64()
      l = r
      r = next.reinterpret_as_int64()
    } else {
      let next = (
          l.reinterpret_as_uint64() + f % self.b.reinterpret_as_uint64()
        ) %
        self.b.reinterpret_as_uint64()
      l = r
      r = next.reinterpret_as_int64()
    }
  }
  if self.rounds % 2 == 1 {
    r * self.a + l
  } else {
    r * self.a + l
  }
}

///|
fn feistel_dec(self : Permuter, c : Int64) -> Int64 {
  let mut l = c % self.a
  let mut r = c / self.a
  for j = self.rounds - 1; j >= 0; j = j - 1 {
    let prev_r = l
    let f = feistel_round(self.seed, j, prev_r)
    let modulus = if j % 2 == 0 { self.a } else { self.b }
    let shift = (f % modulus.reinterpret_as_uint64()).reinterpret_as_int64()
    let prev_l = pos_mod(r - shift, modulus)
    l = prev_l
    r = prev_r
  }
  r * self.a + l
}

///|
/// Map index `i` in `[0, n)` forward through the bijection.
pub fn Permuter::forward(self : Permuter, i : Int64) -> Int64 {
  if i < 0L || i >= self.n {
    abort("Permuter::forward: index out of bounds")
  }
  if self.n == 1L {
    return 0L
  }
  let mut v = feistel_enc(self, i)
  while v >= self.n {
    v = feistel_enc(self, v)
  }
  v
}

///|
/// Map permuted index `y` in `[0, n)` back to its original index.
pub fn Permuter::inverse(self : Permuter, y : Int64) -> Int64 {
  if y < 0L || y >= self.n {
    abort("Permuter::inverse: index out of bounds")
  }
  if self.n == 1L {
    return 0L
  }
  let mut v = feistel_dec(self, y)
  while v >= self.n {
    v = feistel_dec(self, v)
  }
  v
}

///|
/// One-shot format-preserving random index permutation of `i` in `[0, n)`.
pub fn permute_index(i : Int64, n : Int64, seed : UInt64) -> Int64 {
  Permuter::new(n~, seed~).forward(i)
}
