///|
/// Continuous univariate distributions over any `Rng`. Nothing is cached
/// between calls so interleaved distribution draws remain strictly predictable.
const LOG4 : Double = 1.3862943611198906

///|
const SQ_MAGIC : Double = 2.504077396776274

///|
const NV_MAGIC : Double = 1.71552776992141

///|
/// A normal draw scaled to `mu` and `sigma`, using the 256-layer Ziggurat
/// fast path.
pub fn[R : @contract.Rng] gauss(
  r : R,
  mu~ : Double = 0.0,
  sigma~ : Double = 1.0,
) -> Double {
  mu + sigma * ziggurat_normal(r)
}

///|
/// An exponential draw with rate `lambd` (mean `1/lambd`), using the
/// 256-layer Ziggurat fast path.
pub fn[R : @contract.Rng] expovariate(r : R, lambd : Double) -> Double {
  if lambd <= 0.0 {
    abort("expovariate: lambda must be positive")
  }
  ziggurat_exp(r) / lambd
}

///|
/// A lognormal draw: `exp(gauss(mu, sigma))`.
pub fn[R : @contract.Rng] lognormvariate(
  r : R,
  mu~ : Double = 0.0,
  sigma~ : Double = 1.0,
) -> Double {
  @math.exp(gauss(r, mu~, sigma~))
}

///|
/// A gamma draw with shape `alpha` and scale `beta`, by Marsaglia and Tsang's
/// transform-reject method (and Kennedy-Gentle GS for `alpha < 1`).
pub fn[R : @contract.Rng] gammavariate(
  r : R,
  alpha : Double,
  beta : Double,
) -> Double {
  if alpha <= 0.0 || beta <= 0.0 {
    abort("gammavariate: alpha and beta must be positive")
  }
  if alpha > 1.0 {
    let ainv = (2.0 * alpha - 1.0).sqrt()
    let bbb = alpha - LOG4
    let ccc = alpha + ainv
    while true {
      let u1 = random(r)
      if u1 > 1.0e-7 && u1 < 0.9999999 {
        let u2 = 1.0 - random(r)
        let v = @math.ln(u1 / (1.0 - u1)) / ainv
        let x = alpha * @math.exp(v)
        let z = u1 * u1 * u2
        let rr = bbb + ccc * v - x
        if rr + SQ_MAGIC - 4.5 * z >= 0.0 || rr >= @math.ln(z) {
          return x * beta
        }
      }
    }
    abort("gammavariate: unreachable")
  } else if alpha == 1.0 {
    ziggurat_exp(r) * beta
  } else {
    let e = 2.718281828459045
    while true {
      let u = random(r)
      let b = (e + alpha) / e
      let p = b * u
      let x = if p <= 1.0 {
        @math.pow(p, 1.0 / alpha)
      } else {
        -@math.ln((b - p) / alpha)
      }
      let u1 = random(r)
      if p > 1.0 {
        if u1 <= @math.pow(x, alpha - 1.0) {
          return x * beta
        }
      } else if u1 <= @math.exp(-x) {
        return x * beta
      }
    }
    abort("gammavariate: unreachable")
  }
}

///|
/// A beta draw with shape parameters `alpha` and `beta`.
pub fn[R : @contract.Rng] betavariate(
  r : R,
  alpha : Double,
  beta : Double,
) -> Double {
  let x = gammavariate(r, alpha, 1.0)
  let y = gammavariate(r, beta, 1.0)
  x / (x + y)
}

///|
/// A chi-squared draw with `df` degrees of freedom.
pub fn[R : @contract.Rng] chi_squared(r : R, df : Double) -> Double {
  if df <= 0.0 {
    abort("chi_squared: the degrees of freedom must be positive")
  }
  gammavariate(r, df / 2.0, 2.0)
}

///|
/// A Student's t draw with `nu` degrees of freedom.
pub fn[R : @contract.Rng] student_t(r : R, nu : Double) -> Double {
  if nu <= 0.0 {
    abort("student_t: nu must be positive")
  }
  gauss(r) / (chi_squared(r, nu) / nu).sqrt()
}

///|
/// An F draw with `d1` and `d2` degrees of freedom.
pub fn[R : @contract.Rng] fisher_f(r : R, d1 : Double, d2 : Double) -> Double {
  if d1 <= 0.0 || d2 <= 0.0 {
    abort("fisher_f: the degrees of freedom must be positive")
  }
  let a = chi_squared(r, d1) / d1
  let b = chi_squared(r, d2) / d2
  a / b
}

///|
/// A Cauchy draw with location `loc` and scale `scale`.
pub fn[R : @contract.Rng] cauchy(
  r : R,
  loc~ : Double = 0.0,
  scale~ : Double = 1.0,
) -> Double {
  if scale <= 0.0 {
    abort("cauchy: the scale must be positive")
  }
  loc + scale * @math.tan(@math.PI * (random(r) - 0.5))
}

///|
/// A Laplace draw with location `loc` and scale `scale`.
pub fn[R : @contract.Rng] laplace(
  r : R,
  loc~ : Double = 0.0,
  scale~ : Double = 1.0,
) -> Double {
  if scale <= 0.0 {
    abort("laplace: the scale must be positive")
  }
  let u = random(r) - 0.5
  loc -
  scale *
  (if u < 0.0 { -1.0 } else { 1.0 }) *
  @math.ln(1.0 - 2.0 * (if u < 0.0 { -u } else { u }))
}

///|
/// A logistic draw with location `loc` and scale `scale`.
pub fn[R : @contract.Rng] logistic(
  r : R,
  loc~ : Double = 0.0,
  scale~ : Double = 1.0,
) -> Double {
  if scale <= 0.0 {
    abort("logistic: the scale must be positive")
  }
  let u = random(r)
  loc + scale * @math.ln(u / (1.0 - u))
}

///|
/// A Gumbel draw with location `loc` and scale `scale`.
pub fn[R : @contract.Rng] gumbel(
  r : R,
  loc~ : Double = 0.0,
  scale~ : Double = 1.0,
) -> Double {
  if scale <= 0.0 {
    abort("gumbel: the scale must be positive")
  }
  loc - scale * @math.ln(-@math.ln(random(r)))
}

///|
/// A Rayleigh draw with scale `scale`.
pub fn[R : @contract.Rng] rayleigh(r : R, scale~ : Double = 1.0) -> Double {
  if scale <= 0.0 {
    abort("rayleigh: the scale must be positive")
  }
  scale * (-2.0 * @math.ln(1.0 - random(r))).sqrt()
}

///|
/// A Pareto draw with shape `alpha`.
pub fn[R : @contract.Rng] paretovariate(r : R, alpha : Double) -> Double {
  if alpha <= 0.0 {
    abort("paretovariate: alpha must be positive")
  }
  1.0 / @math.pow(1.0 - random(r), 1.0 / alpha)
}

///|
/// A Weibull draw with scale `alpha` and shape `beta`.
pub fn[R : @contract.Rng] weibullvariate(
  r : R,
  alpha : Double,
  beta : Double,
) -> Double {
  if alpha <= 0.0 || beta <= 0.0 {
    abort("weibullvariate: alpha and beta must be positive")
  }
  alpha * @math.pow(-@math.ln(1.0 - random(r)), 1.0 / beta)
}

///|
/// A von Mises draw with mean angle `mu` and concentration `kappa`.
/// Angles come back in `[0, 2 pi)`.
pub fn[R : @contract.Rng] vonmisesvariate(
  r : R,
  mu : Double,
  kappa : Double,
) -> Double {
  if kappa <= 1.0e-6 {
    return 2.0 * @math.PI * random(r)
  }
  let a = 1.0 + (1.0 + 4.0 * kappa * kappa).sqrt()
  let b = (a - (2.0 * a).sqrt()) / (2.0 * kappa)
  let rad = (1.0 + b * b) / (2.0 * b)
  let mut f = 0.0
  while true {
    let u1 = random(r)
    let z = @math.cos(@math.PI * u1)
    f = (1.0 + rad * z) / (rad + z)
    let c = kappa * (rad - f)
    let u2 = random(r)
    if u2 < c * (2.0 - c) || u2 <= c * @math.exp(1.0 - c) {
      break
    }
  }
  let u3 = random(r)
  let base = mu - 2.0 * @math.PI * (mu / (2.0 * @math.PI)).floor()
  let theta = if u3 > 0.5 { base + @math.acos(f) } else { base - @math.acos(f) }
  if theta < 0.0 {
    theta + 2.0 * @math.PI
  } else if theta >= 2.0 * @math.PI {
    theta - 2.0 * @math.PI
  } else {
    theta
  }
}

///|
/// A normal draw by the ratio-of-uniforms method of Kinderman and Monahan.
pub fn[R : @contract.Rng] normalvariate(
  r : R,
  mu~ : Double = 0.0,
  sigma~ : Double = 1.0,
) -> Double {
  while true {
    let u1 = random(r)
    let u2 = 1.0 - random(r)
    let z = NV_MAGIC * (u1 - 0.5) / u2
    let zz = z * z / 4.0
    if zz <= -@math.ln(u2) {
      return mu + z * sigma
    }
  }
  abort("normalvariate: unreachable")
}

///|
/// A triangular draw between `low` and `high` with peak at `mode`.
pub fn[R : @contract.Rng] triangular(
  r : R,
  low~ : Double = 0.0,
  high~ : Double = 1.0,
  mode? : Double,
) -> Double {
  let mid = match mode {
    Some(m) => m
    None => (low + high) / 2.0
  }
  if high <= low {
    abort("triangular: high must exceed low")
  }
  let mut u = random(r)
  let mut c = (mid - low) / (high - low)
  let mut lo = low
  let mut hi = high
  if u > c {
    u = 1.0 - u
    c = 1.0 - c
    lo = high
    hi = low
  }
  lo + (hi - lo) * (u * c).sqrt()
}

///|
/// Standard normal truncated to `[a, b]` using Robert's (1995) optimal
/// accept-reject proposal (shifted exponential in extreme tails, uniform on
/// narrow central intervals, direct rejection when mass is large).
fn[R : @contract.Rng] sample_std_trunc(r : R, a : Double, b : Double) -> Double {
  if b - a < 1.5 && a <= 0.0 && b >= 0.0 {
    while true {
      let x = a + (b - a) * random(r)
      if random(r) <= @math.exp(-0.5 * x * x) {
        return x
      }
    }
  }
  if a > 0.0 {
    let alpha = (a + (a * a + 4.0).sqrt()) / 2.0
    while true {
      let z = a + ziggurat_exp(r) / alpha
      if z > b {
        continue
      }
      let rho = if a < alpha {
        @math.exp(-0.5 * (alpha - z) * (alpha - z))
      } else {
        @math.exp(
          -0.5 * ((alpha - z) * (alpha - z) - (alpha - a) * (alpha - a)),
        )
      }
      if random(r) <= rho {
        return z
      }
    }
  }
  if b < 0.0 {
    return -sample_std_trunc(r, -b, -a)
  }
  while true {
    let z = ziggurat_normal(r)
    if z >= a && z <= b {
      return z
    }
  }
  abort("truncated_normal: unreachable")
}

///|
/// A normal draw `N(mu, sigma^2)` strictly truncated to `[low, high]`.
/// Handles extreme tails (such as `[4.0, 6.0]`) efficiently via Robert's
/// exponential proposal without naive rejection stalls.
pub fn[R : @contract.Rng] truncated_normal(
  r : R,
  mu~ : Double = 0.0,
  sigma~ : Double = 1.0,
  low~ : Double,
  high~ : Double,
) -> Double {
  if sigma <= 0.0 {
    abort("truncated_normal: sigma must be positive")
  }
  if high <= low {
    abort("truncated_normal: high must exceed low")
  }
  let a = (low - mu) / sigma
  let b = (high - mu) / sigma
  let z = sample_std_trunc(r, a, b)
  let v = mu + sigma * z
  if v < low {
    low
  } else if v > high {
    high
  } else {
    v
  }
}
