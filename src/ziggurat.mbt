///|
/// Marsaglia-Tsang 256-layer Ziggurat fast path for standard normal and
/// standard exponential draws. Tables are pure read-only functions of the
/// published constants, identical across all four MoonBit backends.
const ZIG_N : Int32 = 256

///|
const ZIG_NORM_R : Double = 3.6541528853610088

///|
const ZIG_NORM_V : Double = 0.00492867323399

///|
const ZIG_EXP_R : Double = 7.69711747013104972

///|
const ZIG_EXP_V : Double = 0.0039496598225815571993

///|
fn build_zig_norm() -> (FixedArray[Double], FixedArray[Double]) {
  let x = FixedArray::make(ZIG_N + 1, 0.0)
  let f = FixedArray::make(ZIG_N + 1, 0.0)
  let f1 = @math.exp(-0.5 * ZIG_NORM_R * ZIG_NORM_R)
  x[0] = ZIG_NORM_V / f1
  x[1] = ZIG_NORM_R
  for i = 2; i < ZIG_N; i = i + 1 {
    let fp = @math.exp(-0.5 * x[i - 1] * x[i - 1])
    x[i] = (-2.0 * @math.ln(ZIG_NORM_V / x[i - 1] + fp)).sqrt()
  }
  x[ZIG_N] = 0.0
  for i = 0; i <= ZIG_N; i = i + 1 {
    f[i] = @math.exp(-0.5 * x[i] * x[i])
  }
  (x, f)
}

///|
fn build_zig_exp() -> (FixedArray[Double], FixedArray[Double]) {
  let x = FixedArray::make(ZIG_N + 1, 0.0)
  let f = FixedArray::make(ZIG_N + 1, 0.0)
  let f1 = @math.exp(-ZIG_EXP_R)
  x[0] = ZIG_EXP_V / f1
  x[1] = ZIG_EXP_R
  for i = 2; i < ZIG_N; i = i + 1 {
    let fp = @math.exp(-x[i - 1])
    x[i] = -@math.ln(ZIG_EXP_V / x[i - 1] + fp)
  }
  x[ZIG_N] = 0.0
  for i = 0; i <= ZIG_N; i = i + 1 {
    f[i] = @math.exp(-x[i])
  }
  (x, f)
}

///|
let zig_norm_tbl : (FixedArray[Double], FixedArray[Double]) = build_zig_norm()

///|
let zig_exp_tbl : (FixedArray[Double], FixedArray[Double]) = build_zig_exp()

///|
/// Draw one standard normal N(0, 1) sample via the 256-layer Ziggurat method.
/// Zero state is cached between draws.
fn[R : @contract.Rng] ziggurat_normal(r : R) -> Double {
  let (xt, ft) = zig_norm_tbl
  let inv_2_52 = 1.0 / 4503599627370496.0
  while true {
    let bits = r.next_u64()
    let i = (bits & 0xFFUL).to_int()
    let sign = if ((bits >> 8) & 1UL) == 0UL { 1.0 } else { -1.0 }
    let u = (bits >> 12).to_double() * inv_2_52
    let x = u * xt[i]
    if x < xt[i + 1] {
      return sign * x
    }
    if i == 0 {
      // Marsaglia tail fallback for |z| > ZIG_NORM_R
      while true {
        let mut u1 = random(r)
        while u1 <= 0.0 {
          u1 = random(r)
        }
        let mut u2 = random(r)
        while u2 <= 0.0 {
          u2 = random(r)
        }
        let tx = -@math.ln(u1) / ZIG_NORM_R
        let ty = -@math.ln(u2)
        if 2.0 * ty >= tx * tx {
          return sign * (ZIG_NORM_R + tx)
        }
      }
    }
    let y = ft[i] + random(r) * (ft[i + 1] - ft[i])
    if y < @math.exp(-0.5 * x * x) {
      return sign * x
    }
  }
  abort("ziggurat_normal: unreachable")
}

///|
/// Draw one standard exponential Exp(1) sample via the 256-layer Ziggurat.
fn[R : @contract.Rng] ziggurat_exp(r : R) -> Double {
  let (xt, ft) = zig_exp_tbl
  let inv_2_53 = 1.0 / 9007199254740992.0
  while true {
    let bits = r.next_u64()
    let i = (bits & 0xFFUL).to_int()
    let u = (bits >> 11).to_double() * inv_2_53
    let x = u * xt[i]
    if x < xt[i + 1] {
      return x
    }
    if i == 0 {
      let mut tail_u = random(r)
      while tail_u <= 0.0 {
        tail_u = random(r)
      }
      return ZIG_EXP_R - @math.ln(tail_u)
    }
    let y = ft[i] + random(r) * (ft[i + 1] - ft[i])
    if y < @math.exp(-x) {
      return x
    }
  }
  abort("ziggurat_exp: unreachable")
}
