///|
/// Discrete count and multivariate/geometric distributions over any `Rng`.

///|
/// A Dirichlet draw of concentration `alpha`: one gamma draw per component,
/// normalized to sum to one. Every component of `alpha` must be positive.
pub fn[R : @contract.Rng] dirichlet(
  r : R,
  alpha : ArrayView[Double],
) -> Array[Double] {
  let n = alpha.length()
  let out : Array[Double] = []
  if n == 0 {
    return out
  }
  let mut total = 0.0
  for i = 0; i < n; i = i + 1 {
    let x = gammavariate(r, alpha[i], 1.0)
    total = total + x
    out.push(x)
  }
  if total > 0.0 {
    for i = 0; i < n; i = i + 1 {
      out[i] = out[i] / total
    }
  }
  out
}

///|
/// The number of trials up to and including the first success, with success
/// probability `p`: support `1, 2, 3, ...`, mean `1/p`.
pub fn[R : @contract.Rng] geometric(r : R, p : Double) -> Int64 {
  if p <= 0.0 || p > 1.0 {
    abort("geometric: p in (0, 1]")
  }
  if p == 1.0 {
    return 1L
  }
  let u = 1.0 - random(r)
  (1.0 + (@math.ln(u) / @math.ln(1.0 - p)).floor()).to_int64()
}

///|
fn log_factorial(k : Double) -> Double {
  if k < 2.0 {
    0.0
  } else {
    let x = k + 1.0
    (x - 0.5) * @math.ln(x) -
    x +
    0.5 * @math.ln(2.0 * @math.PI) +
    1.0 / (12.0 * x) -
    1.0 / (360.0 * x * x * x)
  }
}

///|
/// A Poisson draw with mean `mu`.
pub fn[R : @contract.Rng] poisson(r : R, mu : Double) -> Int64 {
  if mu < 0.0 {
    abort("poisson: mu must not be negative")
  }
  if mu == 0.0 {
    return 0L
  }
  if mu < 30.0 {
    let limit = @math.exp(-mu)
    let mut p = 1.0
    let mut k = 0L
    while true {
      p = p * random(r)
      if p <= limit {
        return k
      }
      k = k + 1L
    }
  }
  let slam = (mu - 0.5).sqrt()
  let loglam = @math.ln(mu)
  let b = 0.931 + 2.53 * slam
  let a = -0.059 + 0.02483 * b
  let invalpha = 1.1239 + 1.1328 / (b - 3.4)
  let vr = 0.9277 - 3.6224 / (b - 2.0)
  while true {
    let u = random(r) - 0.5
    let v = random(r)
    let us = 0.5 - (if u < 0.0 { -u } else { u })
    let k = ((2.0 * a / us + b) * u + mu + 0.43).floor()
    if us >= 0.07 && v <= vr {
      return k.to_int64()
    }
    if k < 0.0 || (us < 0.013 && v > us) {
      continue
    }
    if @math.ln(v) + @math.ln(invalpha) - @math.ln(a / (us * us) + b) <=
      -mu + k * loglam - log_factorial(k) {
      return k.to_int64()
    }
  }
  abort("poisson: unreachable")
}

///|
/// Number of successes in `n` independent Bernoulli(`p`) trials.
pub fn[R : @contract.Rng] binomialvariate(
  r : R,
  n : Int64,
  p : Double,
) -> Int64 {
  if p < 0.0 || p > 1.0 || n < 0L {
    abort("binomialvariate: p in [0, 1] and n not negative")
  }
  if p == 0.0 || n == 0L {
    return 0L
  }
  if p == 1.0 {
    return n
  }
  let q = 1.0 - p
  let ratio = p / q
  let nn = n.to_double()
  let mut term = @math.pow(q, nn)
  let mut u = random(r)
  let mut k = 0L
  while k < n {
    if u < term {
      return k
    }
    u = u - term
    k = k + 1L
    term = term * (nn - k.to_double() + 1.0) * ratio / k.to_double()
  }
  k
}

///|
/// Bounded Zipf (power-law) draw on `{1, 2, ..., n}` with exponent `s > 0`.
pub fn[R : @contract.Rng] zipf(r : R, n : Int64, s : Double) -> Int64 {
  if n < 1L || s <= 0.0 {
    abort("zipf: n must be >= 1 and s must be positive")
  }
  if n == 1L {
    return 1L
  }
  let mut total = 0.0
  let nn = n.to_int()
  for k = 1; k <= nn; k = k + 1 {
    total = total + @math.pow(k.to_double(), -s)
  }
  let u = random(r) * total
  let mut acc = 0.0
  for k = 1; k <= nn; k = k + 1 {
    acc = acc + @math.pow(k.to_double(), -s)
    if acc >= u {
      return k.to_int64()
    }
  }
  n
}

///|
/// Number of failures before observing `n` successes with success probability
/// `p` (via Gamma-Poisson mixture).
pub fn[R : @contract.Rng] negative_binomial(
  r : R,
  n : Double,
  p : Double,
) -> Int64 {
  if n <= 0.0 || p <= 0.0 || p > 1.0 {
    abort("negative_binomial: n > 0 and p in (0, 1]")
  }
  if p == 1.0 {
    return 0L
  }
  let lam = gammavariate(r, n, (1.0 - p) / p)
  poisson(r, lam)
}

///|
/// Number of good items drawn without replacement in `nsample` draws from an
/// urn with `ngood` good items and `nbad` bad items.
pub fn[R : @contract.Rng] hypergeometric(
  r : R,
  ngood : Int64,
  nbad : Int64,
  nsample : Int64,
) -> Int64 {
  if ngood < 0L || nbad < 0L || nsample < 0L || nsample > ngood + nbad {
    abort("hypergeometric: invalid counts")
  }
  let mut good = ngood
  let mut total = ngood + nbad
  let mut hits = 0L
  for _i = 0L; _i < nsample; _i = _i + 1L {
    if good <= 0L {
      break
    }
    if good >= total {
      hits = hits + (nsample - _i)
      break
    }
    if uniform_index(r, total) < good {
      hits = hits + 1L
      good = good - 1L
    }
    total = total - 1L
  }
  hits
}

///|
/// Multinomial count vector from `n` independent trials with category
/// probabilities `probs` (automatically normalized if their sum differs from 1).
pub fn[R : @contract.Rng] multinomial(
  r : R,
  n : Int64,
  probs : ArrayView[Double],
) -> Array[Int64] {
  let m = probs.length()
  if n < 0L {
    abort("multinomial: n must not be negative")
  }
  let out = Array::make(m, 0L)
  if m == 0 || n == 0L {
    return out
  }
  let mut total = 0.0
  for i = 0; i < m; i = i + 1 {
    if probs[i] < 0.0 {
      abort("multinomial: probabilities must not be negative")
    }
    total = total + probs[i]
  }
  if total <= 0.0 {
    abort("multinomial: probabilities must have positive sum")
  }
  let mut rem_n = n
  let mut rem_p = total
  for i = 0; i < m - 1 && rem_n > 0L; i = i + 1 {
    let pi = probs[i] / rem_p
    let clamped = if pi < 0.0 { 0.0 } else if pi > 1.0 { 1.0 } else { pi }
    let c = binomialvariate(r, rem_n, clamped)
    out[i] = c
    rem_n = rem_n - c
    rem_p = rem_p - probs[i]
  }
  if rem_n > 0L {
    out[m - 1] = rem_n
  }
  out
}

///|
/// Uniformly distributed unit vector on the `(dim - 1)`-sphere `S^{dim-1}`.
pub fn[R : @contract.Rng] unit_sphere(r : R, dim : Int32) -> Array[Double] {
  if dim < 1 {
    abort("unit_sphere: dim must be at least 1")
  }
  while true {
    let v = Array::make(dim, 0.0)
    let mut norm2 = 0.0
    for i = 0; i < dim; i = i + 1 {
      let x = ziggurat_normal(r)
      v[i] = x
      norm2 = norm2 + x * x
    }
    if norm2 > 1.0e-30 {
      let inv = 1.0 / norm2.sqrt()
      for i = 0; i < dim; i = i + 1 {
        v[i] = v[i] * inv
      }
      return v
    }
  }
  abort("unit_sphere: unreachable")
}

///|
/// Uniform random 3D rotation quaternion `(w, x, y, z)` under Haar measure on
/// SO(3), using Shoemake's subgroup algorithm.
pub fn[R : @contract.Rng] haar_quat(r : R) -> (Double, Double, Double, Double) {
  let u1 = random(r)
  let u2 = random(r)
  let u3 = random(r)
  let r1 = (1.0 - u1).sqrt()
  let r2 = u1.sqrt()
  let t1 = 2.0 * @math.PI * u2
  let t2 = 2.0 * @math.PI * u3
  (
    r2 * @math.cos(t2),
    r1 * @math.sin(t1),
    r1 * @math.cos(t1),
    r2 * @math.sin(t2),
  )
}
