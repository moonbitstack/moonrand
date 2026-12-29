///|
/// Prime-base Halton low-discrepancy sequence with optional deterministic
/// Faure-style radical-inverse digit scrambling.

///|
let halton_primes : FixedArray[Int32] = [
  2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37, 41, 43, 47, 53, 59, 61, 67, 71, 73,
  79, 83, 89, 97, 101, 103, 107, 109, 113, 127, 131,
]

///|
/// Halton generator for up to 32 dimensions.
pub struct Halton {
  dim : Int32
  perms : Array[FixedArray[Int32]]
  scramble : Bool
  mut idx : UInt64
}

///|
fn make_digit_perm(
  base : Int32,
  seed : UInt64,
  scramble : Bool,
) -> FixedArray[Int32] {
  let p = FixedArray::make(base, 0)
  for i = 0; i < base; i = i + 1 {
    p[i] = i
  }
  if scramble {
    let mut s = @bits.mix64(seed ^ base.to_uint64())
    for i = base - 1; i > 0; i = i - 1 {
      s = @bits.mix64(s + 0x9E3779B97F4A7C15UL)
      let j = (s % (i + 1).to_uint64()).to_int()
      let t = p[i]
      p[i] = p[j]
      p[j] = t
    }
  }
  p
}

///|
/// Construct a `dim`-dimensional Halton generator (`1 <= dim <= 32`).
pub fn Halton::new(dim~ : Int32, scramble? : Bool, seed? : UInt64) -> Halton {
  if dim < 1 || dim > 32 {
    abort("Halton::new: dim must be in [1, 32]")
  }
  let do_scram = match scramble {
    Some(b) => b
    None => true
  }
  let sd = match seed {
    Some(v) => v
    None => 0x517CC1B727220A95UL
  }
  let perms : Array[FixedArray[Int32]] = []
  for d = 0; d < dim; d = d + 1 {
    perms.push(make_digit_perm(halton_primes[d], sd + d.to_uint64(), do_scram))
  }
  { dim, perms, scramble: do_scram, idx: 0UL, }
}

///|
/// Dimension of generated points.
pub fn Halton::dim(self : Halton) -> Int32 {
  self.dim
}

///|
/// Index of the next point to be emitted.
pub fn Halton::index(self : Halton) -> UInt64 {
  self.idx
}

///|
/// Reset back to index 0.
pub fn Halton::reset(self : Halton) -> Unit {
  self.idx = 0UL
}

///|
/// Jump directly to index `target` in O(1).
pub fn Halton::fast_forward(self : Halton, target : UInt64) -> Unit {
  self.idx = target
}

///|
fn radical_inverse(
  n0 : UInt64,
  base : Int32,
  perm : FixedArray[Int32],
  scramble : Bool,
) -> Double {
  let b = base.to_uint64()
  let mut f = 1.0
  let mut r = 0.0
  let mut n = n0
  while n > 0UL {
    f = f / base.to_double()
    let digit = (n % b).to_int()
    let d = if scramble { perm[digit] } else { digit }
    r = r + f * d.to_double()
    n = n / b
  }
  r
}

///|
/// Return the next point in `[0, 1)^dim`.
pub fn Halton::next_point(self : Halton) -> Array[Double] {
  let out = Array::make(self.dim, 0.0)
  // Index offset by 1 avoids returning the all-zero origin on the first call.
  let n = self.idx + 1UL
  for d = 0; d < self.dim; d = d + 1 {
    out[d] = radical_inverse(n, halton_primes[d], self.perms[d], self.scramble)
  }
  self.idx = self.idx + 1UL
  out
}
