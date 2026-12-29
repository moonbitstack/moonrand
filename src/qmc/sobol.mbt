///|
/// Multi-dimensional Sobol' quasi-Monte Carlo low-discrepancy sequence using
/// Joe-Kuo primitive polynomial degrees, coefficients, and initial direction
/// numbers (dimensions 1..21), with optional Laine-Karras Owen nested uniform
/// scrambling.

///|
/// Sobol' generator state for up to 21 dimensions.
pub struct Sobol {
  dim : Int32
  dirs : Array[FixedArray[UInt32]]
  state : FixedArray[UInt32]
  scramble : FixedArray[UInt32]
  do_scramble : Bool
  mut idx : UInt64
}

///|
// Joe-Kuo primitive polynomial metadata for dimensions 2..21:
// (s = degree, a = polynomial coeff bits, m = initial direction numbers).
fn joe_kuo_spec() -> Array[(Int32, UInt32, Array[UInt32])] {
  [
    (1, 0U, [1U]),
    (2, 1U, [1U, 3U]),
    (3, 1U, [1U, 3U, 1U]),
    (3, 2U, [1U, 1U, 1U]),
    (4, 1U, [1U, 1U, 3U, 3U]),
    (4, 4U, [1U, 3U, 5U, 13U]),
    (5, 2U, [1U, 1U, 5U, 5U, 17U]),
    (5, 4U, [1U, 1U, 5U, 5U, 5U]),
    (5, 7U, [1U, 1U, 7U, 11U, 19U]),
    (5, 11U, [1U, 1U, 5U, 1U, 1U]),
    (5, 13U, [1U, 1U, 1U, 3U, 11U]),
    (5, 14U, [1U, 3U, 5U, 5U, 31U]),
    (6, 1U, [1U, 3U, 3U, 9U, 7U, 49U]),
    (6, 13U, [1U, 1U, 1U, 15U, 21U, 21U]),
    (6, 16U, [1U, 3U, 1U, 13U, 27U, 49U]),
    (6, 19U, [1U, 1U, 1U, 15U, 7U, 5U]),
    (6, 22U, [1U, 3U, 1U, 15U, 13U, 25U]),
    (6, 25U, [1U, 1U, 5U, 5U, 19U, 61U]),
    (7, 1U, [1U, 3U, 7U, 11U, 23U, 15U, 103U]),
    (7, 4U, [1U, 3U, 7U, 13U, 13U, 15U, 69U]),
  ]
}

///|
fn build_dir_col(d : Int32) -> FixedArray[UInt32] {
  let v = FixedArray::make(32, 0U)
  if d == 0 {
    for i = 0; i < 32; i = i + 1 {
      v[i] = 1U << (31 - i)
    }
    return v
  }
  let specs = joe_kuo_spec()
  let (s, a, m) = specs[d - 1]
  for i = 0; i < s; i = i + 1 {
    v[i] = m[i] << (31 - i)
  }
  for i = s; i < 32; i = i + 1 {
    let mut x = v[i - s] ^ (v[i - s] >> s)
    for k = 1; k < s; k = k + 1 {
      if ((a >> (s - 1 - k)) & 1U) != 0U {
        x = x ^ v[i - k]
      }
    }
    v[i] = x
  }
  v
}

///|
fn reverse_bits32(x0 : UInt32) -> UInt32 {
  let mut x = x0
  x = ((x >> 1) & 0x55555555U) | ((x & 0x55555555U) << 1)
  x = ((x >> 2) & 0x33333333U) | ((x & 0x33333333U) << 2)
  x = ((x >> 4) & 0x0F0F0F0FU) | ((x & 0x0F0F0F0FU) << 4)
  x = ((x >> 8) & 0x00FF00FFU) | ((x & 0x00FF00FFU) << 8)
  (x >> 16) | (x << 16)
}

///|
/// Laine-Karras hash: a nested uniform bitwise permutation matching Owen
/// scrambling in O(1) time per coordinate.
fn owen_scramble(x0 : UInt32, seed : UInt32) -> UInt32 {
  let mut x = reverse_bits32(x0)
  x = x ^ (x * 0x3d20adeaU)
  x = x + seed
  x = x * ((seed >> 16) | 1U)
  x = x ^ (x * 0x05526c56U)
  x = x ^ (x * 0x53a22864U)
  reverse_bits32(x)
}

///|
/// Construct a `dim`-dimensional Sobol' sequence generator (`1 <= dim <= 21`).
/// When `scramble_seed` is provided, Owen nested uniform scrambling is enabled.
pub fn Sobol::new(dim~ : Int32, scramble_seed? : UInt64) -> Sobol {
  if dim < 1 || dim > 21 {
    abort("Sobol::new: dim must be in [1, 21]")
  }
  let dirs : Array[FixedArray[UInt32]] = []
  let scramble = FixedArray::make(dim, 0U)
  let (do_scramble, base) = match scramble_seed {
    Some(s) => (true, s)
    None => (false, 0UL)
  }
  for d = 0; d < dim; d = d + 1 {
    dirs.push(build_dir_col(d))
    if do_scramble {
      scramble[d] = @bits.mix64(base ^ (d.to_uint64() * 0x9E3779B97F4A7C15UL)).to_uint()
    }
  }
  {
    dim,
    dirs,
    state: FixedArray::make(dim, 0U),
    scramble,
    do_scramble,
    idx: 0UL,
  }
}

///|
/// Dimension of generated points.
pub fn Sobol::dim(self : Sobol) -> Int32 {
  self.dim
}

///|
/// Index of the next point to be emitted.
pub fn Sobol::index(self : Sobol) -> UInt64 {
  self.idx
}

///|
/// Reset sequence back to index 0.
pub fn Sobol::reset(self : Sobol) -> Unit {
  self.idx = 0UL
  for d = 0; d < self.dim; d = d + 1 {
    self.state[d] = 0U
  }
}

///|
/// Skip directly to point `target` in O(dim * 32) time via Gray code.
pub fn Sobol::fast_forward(self : Sobol, target : UInt64) -> Unit {
  self.idx = target
  let gray = target ^ (target >> 1)
  for d = 0; d < self.dim; d = d + 1 {
    let mut acc = 0U
    let col = self.dirs[d]
    for b = 0; b < 32; b = b + 1 {
      if ((gray >> b) & 1UL) != 0UL {
        acc = acc ^ col[b]
      }
    }
    self.state[d] = acc
  }
}

///|
fn ctz(x0 : UInt64) -> Int32 {
  let mut x = x0
  let mut c = 0
  while (x & 1UL) == 0UL && c < 31 {
    x = x >> 1
    c = c + 1
  }
  c
}

///|
/// Return the next point in `[0, 1)^dim` using O(dim) Gray-code stepping.
pub fn Sobol::next_point(self : Sobol) -> Array[Double] {
  let out = Array::make(self.dim, 0.0)
  let scale = 1.0 / 4294967296.0
  for d = 0; d < self.dim; d = d + 1 {
    let raw = if self.do_scramble {
      owen_scramble(self.state[d], self.scramble[d])
    } else {
      self.state[d]
    }
    out[d] = raw.to_double() * scale
  }
  let c = ctz(self.idx + 1UL)
  for d = 0; d < self.dim; d = d + 1 {
    self.state[d] = self.state[d] ^ self.dirs[d][c]
  }
  self.idx = self.idx + 1UL
  out
}
