///|
/// Sampling over any `Rng`: uniform reals, integers, bytes, booleans, and
/// draws from a collection. Names follow Python's `random` where they overlap,
/// but the receiver is always the generator `r`.
///
/// Bounded integer sampling uses Lemire's nearly divisionless algorithm
/// (ACM TOMACS 2019) built on `@bits.mul_wide` so every value in `[0, bound)`
/// has strictly equal probability without bias.

///|
/// Unbiased uniform `UInt64` in `[0, bound)` via Lemire's wide multiply.
#callsite(autofill(loc))
pub fn[R : @contract.Rng] u64_below(
  r : R,
  bound : UInt64,
  loc~ : SourceLoc,
) -> UInt64 {
  if bound == 0UL {
    abort("u64_below: bound must be positive at \{loc}")
  }
  if bound == 1UL {
    return 0UL
  }
  let (lo, hi) = @bits.mul_wide(r.next_u64(), bound)
  if lo < bound {
    let thresh = (0UL - bound) % bound
    let mut l = lo
    let mut h = hi
    while l < thresh {
      let (nl, nh) = @bits.mul_wide(r.next_u64(), bound)
      l = nl
      h = nh
    }
    h
  } else {
    hi
  }
}

///|
/// Unbiased uniform `UInt32` in `[0, bound)` via Lemire's wide multiply.
#callsite(autofill(loc))
pub fn[R : @contract.Rng] u32_below(
  r : R,
  bound : UInt32,
  loc~ : SourceLoc,
) -> UInt32 {
  if bound == 0U {
    abort("u32_below: bound must be positive at \{loc}")
  }
  if bound == 1U {
    return 0U
  }
  let s = bound.to_uint64()
  let mut m = r.next_u32().to_uint64() * s
  let mut l = m & 0xFFFFFFFFUL
  if l < s {
    let thresh = (0x100000000UL - s) % s
    while l < thresh {
      m = r.next_u32().to_uint64() * s
      l = m & 0xFFFFFFFFUL
    }
  }
  (m >> 32).to_uint()
}

///|
fn[R : @contract.Rng] uniform_index(r : R, range : Int64) -> Int64 {
  if range <= 1L {
    return 0L
  }
  u64_below(r, range.reinterpret_as_uint64()).reinterpret_as_int64()
}

///|
/// A uniform `Double` in `[0, 1)`, with 53 bits of resolution, as Python's
/// `random.random` draws it.
pub fn[R : @contract.Rng] random(r : R) -> Double {
  (r.next_u64() >> 11).to_double() / 9007199254740992.0
}

///|
/// A uniform `Double` in `[a, b)`.
pub fn[R : @contract.Rng] uniform(r : R, a : Double, b : Double) -> Double {
  a + (b - a) * random(r)
}

///|
/// `true` with probability `p`, and `false` the rest of the time. `p` outside
/// `[0, 1]` is clamped to certainty or impossibility.
pub fn[R : @contract.Rng] bernoulli(r : R, p~ : Double = 0.5) -> Bool {
  if p <= 0.0 {
    return false
  }
  if p >= 1.0 {
    return true
  }
  random(r) < p
}

///|
/// A uniform integer in the closed interval `[lo, hi]`, unbiased.
pub fn[R : @contract.Rng] randint(r : R, lo : Int64, hi : Int64) -> Int64 {
  if hi < lo {
    return lo
  }
  let span = hi.reinterpret_as_uint64() - lo.reinterpret_as_uint64()
  if span == 0xFFFFFFFFFFFFFFFFUL {
    return r.next_u64().reinterpret_as_int64()
  }
  (lo.reinterpret_as_uint64() + u64_below(r, span + 1UL)).reinterpret_as_int64()
}

///|
/// A uniform integer from `range(start, stop, step)`, as Python's `randrange`.
/// `stop` is required; `start` defaults to 0 and `step` to 1.
#callsite(autofill(loc))
pub fn[R : @contract.Rng] randrange(
  r : R,
  stop : Int64,
  start~ : Int64 = 0,
  step? : Int64,
  loc~ : SourceLoc,
) -> Int64 {
  let step = match step {
    Some(s) => s
    None => 1
  }
  if step == 0 {
    abort("randrange: step is zero at \{loc}")
  }
  let span = stop - start
  let count : Int64 = if step > 0 {
    if span <= 0 {
      0
    } else {
      (span + step - 1) / step
    }
  } else if span >= 0 {
    0
  } else {
    (-span - step - 1) / -step
  }
  if count <= 0 {
    abort("randrange: empty range at \{loc}")
  }
  start + uniform_index(r, count) * step
}

///|
/// `k` low bits of the next word; `k` over 64 returns the whole word.
pub fn[R : @contract.Rng] getrandbits(r : R, k : Int32) -> UInt64 {
  let x = r.next_u64()
  if k <= 0 {
    return 0
  } else if k >= 64 {
    return x
  } else {
    x & ((1UL << k) - 1UL)
  }
}

///|
/// `n` bytes from the stream. A negative count gives an empty `Bytes`.
pub fn[R : @contract.Rng] randbytes(r : R, n : Int32) -> Bytes {
  let out = FixedArray::make(if n < 0 { 0 } else { n }, b'\x00')
  r.fill(out)
  Bytes::from_array(out)
}

///|
/// One element, or `None` for an empty view.
pub fn[R : @contract.Rng, T] choice(r : R, items : ArrayView[T]) -> T? {
  let n = items.length()
  if n == 0 {
    return None
  }
  Some(items[uniform_index(r, n.to_int64()).to_int()])
}

///|
/// `k` elements with replacement; with `weights` they are drawn proportionally.
#callsite(autofill(loc))
pub fn[R : @contract.Rng, T] choices(
  r : R,
  items : ArrayView[T],
  k~ : Int32 = 1,
  weights? : ArrayView[Double],
  loc~ : SourceLoc,
) -> Array[T] {
  let n = items.length()
  let out : Array[T] = []
  if k <= 0 || n == 0 {
    return out
  }
  match weights {
    None =>
      for _i = 0; _i < k; _i = _i + 1 {
        out.push(items[uniform_index(r, n.to_int64()).to_int()])
      }
    Some(w) => {
      let cum = FixedArray::make(n, 0.0)
      let mut total = 0.0
      for i = 0; i < n; i = i + 1 {
        if w[i] < 0.0 {
          abort("choices: a weight must not be negative at \{loc}")
        }
        total = total + w[i]
        cum[i] = total
      }
      if total <= 0.0 {
        for _i = 0; _i < k; _i = _i + 1 {
          out.push(items[uniform_index(r, n.to_int64()).to_int()])
        }
      } else {
        for _i = 0; _i < k; _i = _i + 1 {
          let u = random(r) * total
          let mut lo = 0
          let mut hi = n
          while lo < hi {
            let mid = (lo + hi) / 2
            if cum[mid] < u {
              lo = mid + 1
            } else {
              hi = mid
            }
          }
          out.push(items[if lo >= n { n - 1 } else { lo }])
        }
      }
    }
  }
  out
}

///|
/// `k` distinct elements, by a Fisher-Yates partial shuffle. With `weights`,
/// each place is filled in proportion to remaining element weights.
#callsite(autofill(loc))
pub fn[R : @contract.Rng, T] sample(
  r : R,
  items : ArrayView[T],
  k : Int32,
  weights? : ArrayView[Double],
  loc~ : SourceLoc,
) -> Array[T] {
  let n = items.length()
  let kk = if k < 0 { 0 } else if k > n { n } else { k }
  let a = items.to_owned()
  match weights {
    None =>
      for i = 0; i < kk; i = i + 1 {
        let j = i + uniform_index(r, (n - i).to_int64()).to_int()
        let t = a[i]
        a[i] = a[j]
        a[j] = t
      }
    Some(w) => {
      let remaining = FixedArray::make(n, 0.0)
      let mut total = 0.0
      for i = 0; i < n; i = i + 1 {
        if w[i] < 0.0 {
          abort("sample: a weight must not be negative at \{loc}")
        }
        remaining[i] = w[i]
        total = total + w[i]
      }
      if total > 0.0 {
        for i = 0; i < kk; i = i + 1 {
          let u = random(r) * total
          let mut j = i
          let mut acc = 0.0
          while j < n {
            acc = acc + remaining[j]
            if acc > u {
              break
            }
            j = j + 1
          }
          let pick = if j >= n { n - 1 } else { j }
          let t = a[i]
          a[i] = a[pick]
          a[pick] = t
          let wt = remaining[i]
          remaining[i] = remaining[pick]
          remaining[pick] = wt
          total = total - remaining[i]
        }
      } else {
        for i = 0; i < kk; i = i + 1 {
          let j = i + uniform_index(r, (n - i).to_int64()).to_int()
          let t = a[i]
          a[i] = a[j]
          a[j] = t
        }
      }
    }
  }
  a[0:kk].to_owned()
}

///|
/// Shuffle `a` in place, Fisher-Yates.
pub fn[R : @contract.Rng, T] shuffle(r : R, a : Array[T]) -> Unit {
  let n = a.length()
  for i = n - 1; i > 0; i = i - 1 {
    let j = uniform_index(r, (i + 1).to_int64()).to_int()
    let t = a[i]
    a[i] = a[j]
    a[j] = t
  }
}

///|
/// `0` to `n - 1` in a random order. A negative `n` gives an empty array.
pub fn[R : @contract.Rng] permutation(r : R, n : Int32) -> Array[Int32] {
  let a : Array[Int32] = []
  for i = 0; i < n; i = i + 1 {
    a.push(i)
  }
  shuffle(r, a)
  a
}
